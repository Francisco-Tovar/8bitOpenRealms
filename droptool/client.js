let projectEnemies = [];
let projectItems = [];
let projectTextures = [];
let biomes = [];
let selectedBiome = null;
let activeRarity = 'normal'; // 'normal' | 'elite' | 'boss'
let selectedAtlasKey = 'atlas_floor'; // Currently selected property to map

// Clean display names for all 30 Vector2i properties
const ATLAS_PROP_LABELS = {
  atlas_roof: "Roof Center",
  atlas_roof_var1: "Roof Var 1",
  atlas_roof_var2: "Roof Var 2",
  atlas_floor: "Floor Standard",
  atlas_floor_var1: "Floor Var 1",
  atlas_floor_var2: "Floor Var 2",
  atlas_wall: "Wall Standard",
  atlas_wall_top: "Wall Top Cap",
  atlas_wall_bottom: "Wall Bottom Cap",
  atlas_wall_left: "Wall Left Cap",
  atlas_wall_right: "Wall Right Cap",
  atlas_wall_corner_tl: "Wall Corner TL",
  atlas_wall_corner_tr: "Wall Corner TR",
  atlas_wall_corner_bl: "Wall Corner BL",
  atlas_wall_corner_br: "Wall Corner BR",
  atlas_wall_inner_tl: "Wall Inner Corner TL",
  atlas_wall_inner_tr: "Wall Inner Corner TR",
  atlas_wall_inner_bl: "Wall Inner Corner BL",
  atlas_wall_inner_br: "Wall Inner Corner BR",
  atlas_shadow: "Shadow Soft Wall Edge",
  atlas_shadow_plain: "Shadow Plain",
  atlas_shadow_detail: "Shadow Detail",
  atlas_shadow_corner: "Shadow Corner",
  atlas_shadow_std: "Shadow Standard",
  atlas_shadow_var: "Shadow Variance",
  atlas_facade_l_corner: "Facade Left Corner",
  atlas_facade_r_corner: "Facade Right Corner",
  atlas_wall_alt_brick: "Wall Alt Brick Decor",
  atlas_wall_grate: "Wall Grate Decor",
  atlas_facade_flag: "Facade Flag Banner"
};

// DOM Elements
const biomeSelect = document.getElementById('biome-select');
const basicEnemiesList = document.getElementById('basic-enemies-list');
const eliteEnemiesList = document.getElementById('elite-enemies-list');
const bossSelect = document.getElementById('boss-select');
const addBasicBtn = document.getElementById('add-basic-btn');
const addEliteBtn = document.getElementById('add-elite-btn');
const lootEntriesGrid = document.getElementById('loot-entries-grid');
const addLootBtn = document.getElementById('add-loot-btn');
const saveBtn = document.getElementById('save-btn');
const tabButtons = document.querySelectorAll('.tab-btn');

// View switching
const tabLoot = document.getElementById('tab-loot');
const tabTilemap = document.getElementById('tab-tilemap');
const lootView = document.getElementById('loot-view');
const tilemapView = document.getElementById('tilemap-view');

// Tilemap Editor DOM Elements
const atlasPropertiesList = document.getElementById('atlas-properties-list');
const tilesetImg = document.getElementById('tileset-img');
const tilesetMarker = document.getElementById('tileset-marker');
const tilesetContainer = document.getElementById('tileset-container');
const tilesetTextureSelect = document.getElementById('tileset-texture-select');

// Show notification toast
function showToast(message, isError = false) {
  const existing = document.querySelector('.toast');
  if (existing) existing.remove();
  
  const toast = document.createElement('div');
  toast.className = `toast ${isError ? 'error' : ''}`;
  toast.innerHTML = `<span>${isError ? '⚠️' : '✨'}</span> ${message}`;
  document.body.appendChild(toast);
  
  setTimeout(() => {
    toast.style.opacity = '0';
    toast.style.transform = 'translateY(20px)';
    toast.style.transition = 'all 0.3s';
    setTimeout(() => toast.remove(), 300);
  }, 4000);
}

function populateTextureSelect() {
  tilesetTextureSelect.innerHTML = '';
  
  if (projectTextures.length === 0) {
    const opt = document.createElement('option');
    opt.value = '';
    opt.textContent = 'No textures found';
    opt.disabled = true;
    opt.selected = true;
    tilesetTextureSelect.appendChild(opt);
    return;
  }

  projectTextures.forEach(tex => {
    const opt = document.createElement('option');
    opt.value = tex;
    opt.textContent = tex.replace('res://', '');
    tilesetTextureSelect.appendChild(opt);
  });
}

// Initializer
async function init() {
  try {
    // 1. Fetch project assets (enemies, items, textures)
    const assetsRes = await fetch('/api/project-data');
    const assets = await assetsRes.json();
    projectEnemies = assets.enemies;
    projectItems = assets.items;
    projectTextures = assets.textures || [];

    populateTextureSelect();

    // 2. Fetch biomes
    await reloadBiomes();

    // 3. Setup event listeners
    biomeSelect.addEventListener('change', (e) => {
      const selectedName = e.target.value;
      selectedBiome = biomes.find(b => b.name === selectedName);
      renderAll();
    });

    tilesetTextureSelect.addEventListener('change', (e) => {
      if (!selectedBiome) return;
      const val = e.target.value;
      localStorage.setItem('tileset_texture_' + selectedBiome.name, val);
      
      const webPath = val.startsWith('res://') ? val.replace('res://', '/') : (val.startsWith('/') ? val : '/' + val);
      tilesetImg.alt = 'Tileset Grid Map';
      tilesetImg.src = webPath;
      
      repositionMarker();
    });

    // View Tabs Switching
    tabLoot.addEventListener('click', () => {
      tabLoot.classList.add('active');
      tabTilemap.classList.remove('active');
      lootView.classList.add('active');
      tilemapView.style.display = 'none';
      renderAll();
    });

    tabTilemap.addEventListener('click', () => {
      tabTilemap.classList.add('active');
      tabLoot.classList.remove('active');
      lootView.classList.remove('active');
      tilemapView.style.display = 'flex';
      renderAll();
    });

    tabButtons.forEach(btn => {
      btn.addEventListener('click', (e) => {
        tabButtons.forEach(b => b.classList.remove('active'));
        e.target.classList.add('active');
        activeRarity = e.target.getAttribute('data-rarity');
        renderLoot();
      });
    });

    addBasicBtn.addEventListener('click', () => {
      if (!selectedBiome) return;
      selectedBiome.data.basic_enemy_scenes.push(projectEnemies[0] || "");
      renderEnemies();
    });

    addEliteBtn.addEventListener('click', () => {
      if (!selectedBiome) return;
      selectedBiome.data.elite_enemy_scenes.push(projectEnemies[0] || "");
      renderEnemies();
    });

    bossSelect.addEventListener('change', (e) => {
      if (!selectedBiome) return;
      selectedBiome.data.boss_scene = e.target.value || null;
    });

    addLootBtn.addEventListener('click', () => {
      if (!selectedBiome) return;
      const targetTable = `${activeRarity}_loot_table`;
      selectedBiome.data[targetTable].push({
        item: null,
        is_gold: true,
        drop_chance: 0.5,
        min_amount: 1,
        max_amount: 1,
        enemy_name_filter: ""
      });
      renderLoot();
    });

    saveBtn.addEventListener('click', saveBiomeChanges);

    const stopBtn = document.getElementById('stop-btn');
    stopBtn.addEventListener('click', async () => {
      if (!confirm('Are you sure you want to stop the server? This page will no longer function.')) return;
      
      stopBtn.disabled = true;
      stopBtn.textContent = 'Stopping...';
      
      try {
        const res = await fetch('/api/shutdown', { method: 'POST' });
        if (res.ok) {
          showToast('Server is shutting down. You can now close this tab!');
          document.body.innerHTML = `
            <div style="display: flex; flex-direction: column; align-items: center; justify-content: center; height: 100vh; gap: 20px; text-align: center; font-family: 'Space Grotesk', sans-serif; background-color: var(--bg-primary); color: var(--text-main);">
              <h1 style="font-size: 40px; background: linear-gradient(90deg, #ff3366, #ff7b7b); -webkit-background-clip: text; -webkit-text-fill-color: transparent;">Server Stopped</h1>
              <p style="color: var(--text-muted); font-size: 18px;">The local web tool server has been shut down successfully.</p>
              <p style="color: var(--text-muted); font-size: 14px;">You may safely close this browser window.</p>
            </div>
          `;
        } else {
          showToast('Failed to stop server.', true);
          stopBtn.disabled = false;
          stopBtn.textContent = 'Stop Server';
        }
      } catch (err) {
        // Even if connection drops, it means the server has exited successfully
        showToast('Server is shutting down. You can now close this tab!');
        document.body.innerHTML = `
          <div style="display: flex; flex-direction: column; align-items: center; justify-content: center; height: 100vh; gap: 20px; text-align: center; font-family: 'Space Grotesk', sans-serif; background-color: var(--bg-primary); color: var(--text-main);">
            <h1 style="font-size: 40px; background: linear-gradient(90deg, #ff3366, #ff7b7b); -webkit-background-clip: text; -webkit-text-fill-color: transparent;">Server Stopped</h1>
            <p style="color: var(--text-muted); font-size: 18px;">The local web tool server has been shut down successfully.</p>
            <p style="color: var(--text-muted); font-size: 14px;">You may safely close this browser window.</p>
          </div>
        `;
      }
    });

    // Setup interactive image click handler
    tilesetImg.addEventListener('click', handleTilesetClick);
    tilesetImg.addEventListener('load', () => {
      // Scale image container dynamically based on natural dimensions
      tilesetImg.style.width = (tilesetImg.naturalWidth * 3) + 'px';
      tilesetImg.style.height = (tilesetImg.naturalHeight * 3) + 'px';
      repositionMarker();
    });

    // Make marker adjust window scaling
    window.addEventListener('resize', repositionMarker);

  } catch (err) {
    console.error(err);
    showToast('Failed to initialize project data: ' + err.message, true);
  }
}

// Load / Reload biome list
async function reloadBiomes() {
  const biomesRes = await fetch('/api/biomes');
  biomes = await biomesRes.json();

  biomeSelect.innerHTML = '';
  if (biomes.length === 0) {
    biomeSelect.innerHTML = '<option disabled>No biomes found</option>';
    return;
  }

  biomes.forEach(b => {
    const opt = document.createElement('option');
    opt.value = b.name;
    opt.textContent = `${b.name} (${b.file})`;
    biomeSelect.appendChild(opt);
  });

  // Preserve selection if possible, otherwise default to first
  if (selectedBiome) {
    const stillExists = biomes.find(b => b.name === selectedBiome.name);
    selectedBiome = stillExists || biomes[0];
  } else {
    selectedBiome = biomes[0];
  }

  biomeSelect.value = selectedBiome.name;
  renderAll();
}

// Global UI refresh
function renderAll() {
  if (!selectedBiome) return;
  
  // Render based on active view
  if (lootView.classList.contains('active')) {
    renderEnemies();
    renderLoot();
  } else {
    renderTilemapEditor();
  }
}

// Render Enemy tables in sidebar
function renderEnemies() {
  const data = selectedBiome.data;

  // Basic Enemies
  basicEnemiesList.innerHTML = '';
  data.basic_enemy_scenes.forEach((currentPath, idx) => {
    const row = document.createElement('div');
    row.className = 'enemy-row';
    
    const select = document.createElement('select');
    projectEnemies.forEach(ePath => {
      const opt = document.createElement('option');
      opt.value = ePath;
      opt.textContent = ePath.split('/').pop();
      opt.selected = ePath === currentPath;
      select.appendChild(opt);
    });

    select.addEventListener('change', (e) => {
      data.basic_enemy_scenes[idx] = e.target.value;
    });

    const removeBtn = document.createElement('button');
    removeBtn.className = 'btn-remove';
    removeBtn.innerHTML = '🗑️';
    removeBtn.addEventListener('click', () => {
      data.basic_enemy_scenes.splice(idx, 1);
      renderEnemies();
    });

    row.appendChild(select);
    row.appendChild(removeBtn);
    basicEnemiesList.appendChild(row);
  });

  // Elite Enemies
  eliteEnemiesList.innerHTML = '';
  data.elite_enemy_scenes.forEach((currentPath, idx) => {
    const row = document.createElement('div');
    row.className = 'enemy-row';
    
    const select = document.createElement('select');
    projectEnemies.forEach(ePath => {
      const opt = document.createElement('option');
      opt.value = ePath;
      opt.textContent = ePath.split('/').pop();
      opt.selected = ePath === currentPath;
      select.appendChild(opt);
    });

    select.addEventListener('change', (e) => {
      data.elite_enemy_scenes[idx] = e.target.value;
    });

    const removeBtn = document.createElement('button');
    removeBtn.className = 'btn-remove';
    removeBtn.innerHTML = '🗑️';
    removeBtn.addEventListener('click', () => {
      data.elite_enemy_scenes.splice(idx, 1);
      renderEnemies();
    });

    row.appendChild(select);
    row.appendChild(removeBtn);
    eliteEnemiesList.appendChild(row);
  });

  // Boss Select
  bossSelect.innerHTML = '<option value="">No Boss</option>';
  projectEnemies.forEach(ePath => {
    const opt = document.createElement('option');
    opt.value = ePath;
    opt.textContent = ePath.split('/').pop();
    opt.selected = ePath === data.boss_scene;
    bossSelect.appendChild(opt);
  });
}

// Render Loot Tables
function renderLoot() {
  lootEntriesGrid.innerHTML = '';
  if (!selectedBiome) return;

  const targetTable = `${activeRarity}_loot_table`;
  const tableData = selectedBiome.data[targetTable] || [];

  if (tableData.length === 0) {
    lootEntriesGrid.innerHTML = `<div style="text-align: center; color: var(--text-muted); padding: 40px 0;">No loot items configured for this rarity. Click "Add Loot Entry" to create one.</div>`;
    return;
  }

  tableData.forEach((entry, idx) => {
    const card = document.createElement('div');
    card.className = `loot-card ${entry.is_gold ? 'gold-card' : 'item-card'}`;

    // 1. Gold Toggle
    const toggleLabel = document.createElement('label');
    toggleLabel.className = 'gold-toggle';
    toggleLabel.innerHTML = `
      <input type="checkbox" ${entry.is_gold ? 'checked' : ''}>
      <div class="toggle-switch"></div>
      <span style="font-size: 13px; font-weight: 600;">${entry.is_gold ? '💰 Gold' : '📦 Item'}</span>
    `;

    const checkbox = toggleLabel.querySelector('input');
    checkbox.addEventListener('change', (e) => {
      entry.is_gold = e.target.checked;
      if (entry.is_gold) entry.item = null;
      renderLoot();
    });

    card.appendChild(toggleLabel);

    // 2. Item Dropdown (hidden if is_gold)
    if (!entry.is_gold) {
      const itemGroup = document.createElement('div');
      itemGroup.className = 'loot-input-group';
      itemGroup.innerHTML = `<label>Target Item</label>`;
      
      const select = document.createElement('select');
      projectItems.forEach(iPath => {
        const opt = document.createElement('option');
        opt.value = iPath;
        opt.textContent = iPath.split('/').pop().replace('.tres', '');
        opt.selected = iPath === entry.item;
        select.appendChild(opt);
      });
      
      if (!entry.item && projectItems.length > 0) {
        entry.item = projectItems[0];
      }

      select.addEventListener('change', (e) => {
        entry.item = e.target.value;
      });

      itemGroup.appendChild(select);
      card.appendChild(itemGroup);
    }

    // 3. Drop Chance Input (%)
    const chanceGroup = document.createElement('div');
    chanceGroup.className = 'loot-input-group';
    chanceGroup.innerHTML = `
      <label>Drop Chance (%)</label>
      <input type="number" min="0" max="100" step="1" value="${Math.round(entry.drop_chance * 100)}">
    `;
    chanceGroup.querySelector('input').addEventListener('input', (e) => {
      entry.drop_chance = (parseFloat(e.target.value) || 0) / 100;
    });
    card.appendChild(chanceGroup);

    // 4. Amount Range inputs
    const minGroup = document.createElement('div');
    minGroup.className = 'loot-input-group';
    minGroup.style.width = '80px';
    minGroup.innerHTML = `
      <label>Min Qty</label>
      <input type="number" min="1" value="${entry.min_amount}">
    `;
    minGroup.querySelector('input').addEventListener('input', (e) => {
      entry.min_amount = parseInt(e.target.value, 10) || 1;
    });
    card.appendChild(minGroup);

    const maxGroup = document.createElement('div');
    maxGroup.className = 'loot-input-group';
    maxGroup.style.width = '80px';
    maxGroup.innerHTML = `
      <label>Max Qty</label>
      <input type="number" min="1" value="${entry.max_amount}">
    `;
    maxGroup.querySelector('input').addEventListener('input', (e) => {
      entry.max_amount = parseInt(e.target.value, 10) || 1;
    });
    card.appendChild(maxGroup);

    // 5. Enemy Name Filter Input
    const filterGroup = document.createElement('div');
    filterGroup.className = 'loot-input-group';
    filterGroup.innerHTML = `
      <label>Enemy Filter (Optional)</label>
      <input type="text" placeholder="e.g. Crab" value="${entry.enemy_name_filter || ''}">
    `;
    filterGroup.querySelector('input').addEventListener('input', (e) => {
      entry.enemy_name_filter = e.target.value.trim();
    });
    card.appendChild(filterGroup);

    // 6. Delete Button
    const deleteBtn = document.createElement('button');
    deleteBtn.className = 'btn-remove';
    deleteBtn.style.marginLeft = 'auto';
    deleteBtn.innerHTML = '❌';
    deleteBtn.addEventListener('click', () => {
      tableData.splice(idx, 1);
      renderLoot();
    });
    card.appendChild(deleteBtn);

    lootEntriesGrid.appendChild(card);
  });
}

// Render Tilemap Editor View
function renderTilemapEditor() {
  if (!selectedBiome) return;
  const data = selectedBiome.data;

  // 1. Determine which texture path to load
  let activeTexture = localStorage.getItem('tileset_texture_' + selectedBiome.name);
  if (!activeTexture && data.texture_path) {
    activeTexture = data.texture_path;
  }
  if (!activeTexture && projectTextures.length > 0) {
    const isDungeon = selectedBiome.name.toLowerCase().includes('dungeon');
    const foundMatch = projectTextures.find(t => t.toLowerCase().includes(isDungeon ? 'dungeon' : 'town'));
    activeTexture = foundMatch || projectTextures[0];
  }

  if (activeTexture) {
    tilesetTextureSelect.value = activeTexture;
    const webPath = activeTexture.startsWith('res://') ? activeTexture.replace('res://', '/') : (activeTexture.startsWith('/') ? activeTexture : '/' + activeTexture);
    tilesetImg.alt = 'Tileset Grid Map';
    if (tilesetImg.getAttribute('src') !== webPath) {
      tilesetImg.src = webPath;
    }
  } else {
    tilesetImg.src = '';
    tilesetImg.alt = 'No tileset texture found in this biome.';
    tilesetMarker.style.display = 'none';
  }

  // 2. Render List of Atlas coordinates variables
  atlasPropertiesList.innerHTML = '';
  
  // Expose the 30 coordinates in clean labeled cards
  Object.keys(ATLAS_PROP_LABELS).forEach(key => {
    const coords = data.atlasProps[key] || { x: 0, y: 0 };
    
    const row = document.createElement('div');
    row.className = `atlas-prop-row ${key === selectedAtlasKey ? 'active' : ''}`;
    row.innerHTML = `
      <span class="atlas-prop-name">${ATLAS_PROP_LABELS[key]}</span>
      <span class="atlas-prop-coords">X: ${coords.x}, Y: ${coords.y}</span>
    `;

    row.addEventListener('click', () => {
      selectedAtlasKey = key;
      // Re-render rows to update active target highlight
      const allRows = atlasPropertiesList.querySelectorAll('.atlas-prop-row');
      allRows.forEach(r => r.classList.remove('active'));
      row.classList.add('active');
      repositionMarker();
    });

    atlasPropertiesList.appendChild(row);
  });

  repositionMarker();
}

// Position visual marker highlight over selected tile
function repositionMarker() {
  if (!selectedBiome || !selectedBiome.data.atlasProps) return;
  const coords = selectedBiome.data.atlasProps[selectedAtlasKey];
  if (!coords || !tilesetImg.complete || !tilesetImg.naturalWidth) {
    tilesetMarker.style.display = 'none';
    return;
  }

  const rect = tilesetImg.getBoundingClientRect();
  const scale = rect.width / tilesetImg.naturalWidth;
  const size = 16 * scale;

  tilesetMarker.style.width = size + 'px';
  tilesetMarker.style.height = size + 'px';
  tilesetMarker.style.left = (coords.x * size) + 'px';
  tilesetMarker.style.top = (coords.y * size) + 'px';
  tilesetMarker.style.display = 'block';
}

// Click listener inside tileset image container
function handleTilesetClick(e) {
  if (!selectedBiome || !selectedBiome.data.atlasProps || !tilesetImg.naturalWidth) return;

  const rect = tilesetImg.getBoundingClientRect();
  const clickX = e.clientX - rect.left;
  const clickY = e.clientY - rect.top;

  const scale = rect.width / tilesetImg.naturalWidth;
  const size = 16 * scale;

  const gridX = Math.floor(clickX / size);
  const gridY = Math.floor(clickY / size);

  // Bounds guard
  const maxGridX = Math.floor(tilesetImg.naturalWidth / 16) - 1;
  const maxGridY = Math.floor(tilesetImg.naturalHeight / 16) - 1;

  if (gridX >= 0 && gridX <= maxGridX && gridY >= 0 && gridY <= maxGridY) {
    // Update local state coordinates
    selectedBiome.data.atlasProps[selectedAtlasKey] = { x: gridX, y: gridY };
    
    // Refresh list coordinate numbers
    renderTilemapEditor();
  }
}

// Save all biome configuration back to server
async function saveBiomeChanges() {
  if (!selectedBiome) return;

  saveBtn.disabled = true;
  saveBtn.textContent = 'Saving...';

  try {
    const res = await fetch(`/api/biomes/${selectedBiome.name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(selectedBiome.data)
    });

    const result = await res.json();
    if (res.ok && result.success) {
      showToast(`Successfully saved biome: ${selectedBiome.name}!`);
    } else {
      showToast(result.error || 'Failed to save biome', true);
    }
  } catch (err) {
    console.error(err);
    showToast('Network error during save: ' + err.message, true);
  } finally {
    saveBtn.disabled = false;
    saveBtn.textContent = 'Save Changes';
  }
}

// Launch
window.addEventListener('DOMContentLoaded', init);
