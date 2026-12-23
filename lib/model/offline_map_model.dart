/// Where the live map's pictures come from. One place, so every map uses the
/// same server.
/// shortcut: the public OpenStreetMap server is fine for a demo, but its rules
/// forbid heavy use and bulk downloads. Before launch, point this at a tile
/// server the project controls (or a paid provider).
const tileUrlTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const tileUserAgent = 'com.example.sajilyatra.sajilyatra';
