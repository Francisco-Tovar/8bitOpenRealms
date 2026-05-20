const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 3000;
const PROJECT_ROOT = path.join(__dirname, '..');

// Helper to recursively scan folders for files with specific extension
function scanDir(dir, ext, list = []) {
  const fullDir = path.join(PROJECT_ROOT, dir);
  if (!fs.existsSync(fullDir)) return list;
  
  function recurse(currentDir) {
    const files = fs.readdirSync(currentDir, { withFileTypes: true });
    for (const file of files) {
      const fullPath = path.join(currentDir, file.name);
      if (file.isDirectory()) {
        recurse(fullPath);
      } else if (file.isFile() && file.name.endsWith(ext)) {
        const rel = path.relative(PROJECT_ROOT, fullPath).replace(/\\/g, '/');
        list.push(`res://${rel}`);
      }
    }
  }
  
  recurse(fullDir);
  return list;
}

// Read tileset resource and find path to texture image
function getTilesetTexture(tilesetResPath) {
  if (!tilesetResPath) return null;
  const localPath = path.join(PROJECT_ROOT, tilesetResPath.replace('res://', ''));
  if (!fs.existsSync(localPath)) return null;
  const content = fs.readFileSync(localPath, 'utf-8');
  const match = content.match(/path="(res:\/\/[^"]+\.png)"/);
  return match ? match[1] : null;
}

// Helper to parse all atlas_ Vector2i coordinates from resource fields
function parseAtlasProps(resourceProps) {
  const atlasProps = {};
  for (const [key, val] of Object.entries(resourceProps)) {
    if (key.startsWith('atlas_')) {
      const match = val.match(/Vector2i\(([-0-9]+),\s*([-0-9]+)\)/);
      if (match) {
        atlasProps[key] = { x: parseInt(match[1], 10), y: parseInt(match[2], 10) };
      } else {
        // Default fallback if not matching Vector2i format
        atlasProps[key] = { x: 0, y: 0 };
      }
    }
  }
  return atlasProps;
}

// Custom parser for Godot .tres Biome files
function parseTres(content) {
  const extResources = {}; // id -> path
  const subResources = {}; // id -> data object
  const resourceProps = {}; // key -> value

  const blocks = content.split(/\n(?=\[)/);
  for (const block of blocks) {
    const trimmed = block.trim();
    if (!trimmed) continue;
    
    const lines = trimmed.split('\n');
    const header = lines[0];
    
    if (header.startsWith('[ext_resource')) {
      const pathMatch = header.match(/path="([^"]+)"/);
      const idMatch = header.match(/id="([^"]+)"/);
      if (pathMatch && idMatch) {
        extResources[idMatch[1]] = pathMatch[1];
      }
    } else if (header.startsWith('[sub_resource')) {
      const idMatch = header.match(/id="([^"]+)"/);
      if (idMatch) {
        const subId = idMatch[1];
        const data = {};
        for (let i = 1; i < lines.length; i++) {
          const line = lines[i].trim();
          if (!line) continue;
          const eqIdx = line.indexOf('=');
          if (eqIdx !== -1) {
            const key = line.slice(0, eqIdx).trim();
            const val = line.slice(eqIdx + 1).trim();
            data[key] = val;
          }
        }
        subResources[subId] = data;
      }
    } else if (header.startsWith('[resource]')) {
      for (let i = 1; i < lines.length; i++) {
        const line = lines[i].trim();
        if (!line) continue;
        const eqIdx = line.indexOf('=');
        if (eqIdx !== -1) {
          const key = line.slice(0, eqIdx).trim();
          const val = line.slice(eqIdx + 1).trim();
          resourceProps[key] = val;
        }
      }
    }
  }

  const resolveExt = (val) => {
    const match = val && val.match(/ExtResource\("([^"]+)"\)/);
    return match ? extResources[match[1]] : null;
  };

  const parseArrayExt = (val) => {
    if (!val) return [];
    const matches = [...val.matchAll(/ExtResource\("([^"]+)"\)/g)];
    return matches.map(m => extResources[m[1]]).filter(Boolean);
  };

  const parseArraySub = (val) => {
    if (!val) return [];
    const matches = [...val.matchAll(/SubResource\("([^"]+)"\)/g)];
    return matches.map(m => {
      const subId = m[1];
      const subData = subResources[subId];
      if (!subData) return null;
      return {
        item: resolveExt(subData.item),
        is_gold: subData.is_gold === 'true',
        drop_chance: parseFloat(subData.drop_chance || '0'),
        min_amount: parseInt(subData.min_amount || '0', 10),
        max_amount: parseInt(subData.max_amount || '0', 10),
        enemy_name_filter: (subData.enemy_name_filter || '').replace(/^"|"$/g, '')
      };
    }).filter(Boolean);
  };

  const tilesetPath = resolveExt(resourceProps.tileset);

  return {
    tileset: tilesetPath,
    texture_path: getTilesetTexture(tilesetPath),
    basic_enemy_scenes: parseArrayExt(resourceProps.basic_enemy_scenes),
    elite_enemy_scenes: parseArrayExt(resourceProps.elite_enemy_scenes),
    boss_scene: resolveExt(resourceProps.boss_scene),
    normal_loot_table: parseArraySub(resourceProps.normal_loot_table),
    elite_loot_table: parseArraySub(resourceProps.elite_loot_table),
    boss_loot_table: parseArraySub(resourceProps.boss_loot_table),
    atlasProps: parseAtlasProps(resourceProps),
    rawProps: resourceProps
  };
}

// Reconstructs Godot .tres Biome file from clean JSON structure
function writeTres(data) {
  const extList = [];
  const addExt = (path) => {
    if (path && !extList.includes(path)) extList.push(path);
  };

  const scriptPath = "res://src/World/Biome.gd";
  const lootEntryScriptPath = "res://src/World/LootEntry.gd";
  addExt(scriptPath);
  addExt(lootEntryScriptPath);

  if (data.tileset) addExt(data.tileset);
  data.basic_enemy_scenes.forEach(addExt);
  data.elite_enemy_scenes.forEach(addExt);
  if (data.boss_scene) addExt(data.boss_scene);

  const allLoot = [
    ...data.normal_loot_table,
    ...data.elite_loot_table,
    ...data.boss_loot_table
  ];
  allLoot.forEach(entry => {
    if (entry.item) addExt(entry.item);
  });

  const extMap = {};
  extList.forEach((path, idx) => {
    extMap[path] = `${idx + 1}_ext`;
  });
  
  const getExtId = (path) => extMap[path];

  let extLines = '';
  extList.forEach(path => {
    let type = 'Resource';
    if (path.endsWith('.tscn')) type = 'PackedScene';
    else if (path.endsWith('.tres') && path.includes('TileSet')) type = 'TileSet';
    else if (path.endsWith('.gd')) type = 'Script';
    extLines += `[ext_resource type="${type}" path="${path}" id="${extMap[path]}"]\n`;
  });

  let subLines = '';
  let subCount = 0;

  const generateLootSub = (entry, rarityName) => {
    subCount++;
    const subId = `Resource_${rarityName}_${subCount}`;
    const itemVal = entry.item ? `ExtResource("${getExtId(entry.item)}")` : 'null';
    
    subLines += `\n[sub_resource type="Resource" id="${subId}"]
script = ExtResource("${getExtId(lootEntryScriptPath)}")
item = ${itemVal}
is_gold = ${entry.is_gold ? 'true' : 'false'}
drop_chance = ${entry.drop_chance}
min_amount = ${entry.min_amount}
max_amount = ${entry.max_amount}
enemy_name_filter = "${entry.enemy_name_filter || ''}"
`;
    return subId;
  };

  const normalSubIds = data.normal_loot_table.map(e => generateLootSub(e, 'normal'));
  const eliteSubIds = data.elite_loot_table.map(e => generateLootSub(e, 'elite'));
  const bossSubIds = data.boss_loot_table.map(e => generateLootSub(e, 'boss'));

  let resLines = '\n[resource]\n';
  resLines += `script = ExtResource("${getExtId(scriptPath)}")\n`;
  if (data.tileset) {
    resLines += `tileset = ExtResource("${getExtId(data.tileset)}")\n`;
  }

  // Write all other raw properties, skipping system and atlas ones since we generate them dynamically
  const skipProps = ['script', 'tileset', 'basic_enemy_scenes', 'elite_enemy_scenes', 'boss_scene', 'normal_loot_table', 'elite_loot_table', 'boss_loot_table'];
  for (const [key, val] of Object.entries(data.rawProps || {})) {
    if (skipProps.includes(key) || key.startsWith('atlas_')) continue;
    resLines += `${key} = ${val}\n`;
  }

  // Write updated atlas coordinates
  for (const [key, coords] of Object.entries(data.atlasProps || {})) {
    resLines += `${key} = Vector2i(${coords.x}, ${coords.y})\n`;
  }

  const basicEnemyIds = data.basic_enemy_scenes.map(path => `ExtResource("${getExtId(path)}")`).join(', ');
  resLines += `basic_enemy_scenes = Array[PackedScene]([${basicEnemyIds}])\n`;

  const eliteEnemyIds = data.elite_enemy_scenes.map(path => `ExtResource("${getExtId(path)}")`).join(', ');
  resLines += `elite_enemy_scenes = Array[PackedScene]([${eliteEnemyIds}])\n`;

  if (data.boss_scene) {
    resLines += `boss_scene = ExtResource("${getExtId(data.boss_scene)}")\n`;
  } else {
    resLines += `boss_scene = null\n`;
  }

  const normalSubs = normalSubIds.map(id => `SubResource("${id}")`).join(', ');
  resLines += `normal_loot_table = Array[ExtResource("${getExtId(lootEntryScriptPath)}")]([${normalSubs}])\n`;

  const eliteSubs = eliteSubIds.map(id => `SubResource("${id}")`).join(', ');
  resLines += `elite_loot_table = Array[ExtResource("${getExtId(lootEntryScriptPath)}")]([${eliteSubs}])\n`;

  const bossSubs = bossSubIds.map(id => `SubResource("${id}")`).join(', ');
  resLines += `boss_loot_table = Array[ExtResource("${getExtId(lootEntryScriptPath)}")]([${bossSubs}])\n`;

  const loadSteps = extList.length + subCount + 1;
  const header = `[gd_resource type="Resource" script_class="Biome" load_steps=${loadSteps} format=3]\n\n`;

  return header + extLines + subLines + resLines;
}

// Router and Server Configuration
const server = http.createServer((req, res) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  const method = req.method;
  console.log(`[${new Date().toLocaleTimeString()}] ${method} ${url.pathname}`);

  // Enable CORS
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  if (method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  // 0. POST /api/shutdown - Shut down the server
  if (method === 'POST' && url.pathname === '/api/shutdown') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ success: true, message: 'Server shutting down...' }));
    console.log('Shutting down server by user request...');
    setTimeout(() => {
      process.exit(0);
    }, 500);
    return;
  }

  // 1. GET /api/project-data - Get all enemies, items, and PNG textures
  if (method === 'GET' && url.pathname === '/api/project-data') {
    const enemies = [
      ...scanDir('src/Enemies', '.tscn'),
      ...scanDir('src/Bosses', '.tscn')
    ];
    const items = scanDir('src/Items', '.tres');
    const textures = scanDir('src/Assets', '.png');
    
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ enemies, items, textures }));
    return;
  }

  // 2. GET /api/biomes - List all biomes and their configurations
  if (method === 'GET' && url.pathname === '/api/biomes') {
    const biomesDir = path.join(PROJECT_ROOT, 'src', 'World', 'Biomes');
    if (!fs.existsSync(biomesDir)) {
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify([]));
      return;
    }

    const files = fs.readdirSync(biomesDir).filter(f => f.endsWith('.tres') && f !== 'DungeonTileSet.tres' && f !== 'TownTileSet.tres');
    const result = files.map(file => {
      const filePath = path.join(biomesDir, file);
      const content = fs.readFileSync(filePath, 'utf-8');
      const parsed = parseTres(content);
      return {
        name: file.replace('.tres', ''),
        file: file,
        data: parsed
      };
    });

    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(result));
    return;
  }

  // 3. POST /api/biomes/:name - Save updated biome configurations
  if (method === 'POST' && url.pathname.startsWith('/api/biomes/')) {
    const biomeName = url.pathname.slice(12);
    const biomePath = path.join(PROJECT_ROOT, 'src', 'World', 'Biomes', `${biomeName}.tres`);

    if (!fs.existsSync(biomePath)) {
      res.writeHead(404, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: `Biome ${biomeName} not found` }));
      return;
    }

    let body = '';
    req.on('data', chunk => { body += chunk; });
    req.on('end', () => {
      try {
        const payload = JSON.parse(body);
        const reconstructedTres = writeTres(payload);
        fs.writeFileSync(biomePath, reconstructedTres, 'utf-8');
        
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ success: true, message: `Successfully updated ${biomeName}.tres` }));
      } catch (err) {
        console.error(err);
        res.writeHead(500, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: err.message }));
      }
    });
    return;
  }

  // 4. Serve Static Frontend Files & Assets from project root (e.g. tilemap images)
  let filePath;
  if (url.pathname.startsWith('/src/Assets/')) {
    filePath = path.join(PROJECT_ROOT, url.pathname);
  } else {
    filePath = path.join(__dirname, url.pathname === '/' ? 'index.html' : url.pathname);
  }
  
  // Guard to ensure no path traversal outside PROJECT_ROOT
  if (!filePath.toLowerCase().startsWith(PROJECT_ROOT.toLowerCase())) {
    res.writeHead(403);
    res.end('Access Denied');
    return;
  }

  if (fs.existsSync(filePath) && fs.statSync(filePath).isFile()) {
    let contentType = 'text/html';
    if (filePath.endsWith('.css')) contentType = 'text/css';
    else if (filePath.endsWith('.js')) contentType = 'application/javascript';
    else if (filePath.endsWith('.png')) contentType = 'image/png';
    else if (filePath.endsWith('.json')) contentType = 'application/json';

    res.writeHead(200, { 'Content-Type': contentType });
    fs.createReadStream(filePath).pipe(res);
  } else {
    res.writeHead(404);
    res.end('Not Found');
  }
});

server.listen(PORT, () => {
  console.log(`==================================================`);
  console.log(`  8-bit Open Realms: Biome & Loot Table Editor UI  `);
  console.log(`  Running locally at: http://localhost:${PORT}      `);
  console.log(`==================================================`);
});
