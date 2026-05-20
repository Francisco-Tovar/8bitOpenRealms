const http = require('http');

http.get('http://localhost:3000/src/Assets/kenney_tiny-town/Tilemap/tilemap_packed.png', (res) => {
  console.log('Status Code:', res.statusCode);
  console.log('Headers:', res.headers);
  process.exit(0);
}).on('error', (err) => {
  console.error('Error:', err.message);
  process.exit(1);
});
