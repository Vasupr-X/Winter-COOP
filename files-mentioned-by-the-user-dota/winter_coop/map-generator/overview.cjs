const fs = require("node:fs");
const path = require("node:path");

const size = 512;
const extent = 6200;
const overviewUnits = 1024; // Dota uses a 1024-unit reference image for overview scale.
const corner = Math.SQRT2 - 1;
const output = path.join(__dirname, "../content/dota_addons/winter_coop/materials/overviews");
const resource = path.join(__dirname, "../game/dota_addons/winter_coop/resource/overviews");
const image = Buffer.alloc(18 + size * size * 3);
image[2] = 2;
image.writeUInt16LE(size, 12);
image.writeUInt16LE(size, 14);
image[16] = 24;
image[17] = 32;

function octagon(x, y, radius) {
    return Math.max(Math.abs(x), Math.abs(y)) <= radius &&
        Math.abs(x) + Math.abs(y) <= radius * (1 + corner);
}

for (let row = 0; row < size; row++) {
    for (let col = 0; col < size; col++) {
        const x = (2 * (col + 0.5) / size - 1) * extent;
        const y = (1 - 2 * (row + 0.5) / size) * extent;
        const north = y > 4000 && y < 5560 && Math.abs(x) < 1000;
        const south = y < -4000 && y > -5900 && Math.abs(x) < 1280;
        const shop = Math.abs(x) > 4000 && Math.abs(x) < 5560 && Math.abs(y) < 1000;
        let rgb = [13, 22, 32];
        if (octagon(x, y, 4288) || north || south || shop) rgb = [64, 83, 106];
        if (octagon(x, y, 4000)) rgb = [141, 160, 177];
        if (octagon(x, y, 1360)) rgb = [69, 135, 174];
        if (octagon(x, y, 1000)) rgb = [208, 221, 231];
        if (Math.min(Math.abs(x), Math.abs(y)) < 332 &&
            Math.max(Math.abs(x), Math.abs(y)) >= 980 &&
            Math.max(Math.abs(x), Math.abs(y)) < 1512) rgb = [175, 192, 207];
        if (north && y > 4860) rgb = [164, 135, 86];
        if (shop && Math.abs(x) > 4600) rgb = x < 0 ? [149, 122, 91] : [104, 139, 173];
        if (south && y < -4700) rgb = [123, 151, 170];
        if (Math.min(Math.abs(x), Math.abs(y)) < 560 &&
            Math.max(Math.abs(x), Math.abs(y)) >= 4000 &&
            Math.max(Math.abs(x), Math.abs(y)) <= 4288) rgb = [141, 160, 177];
        const offset = 18 + 3 * (row * size + col);
        image[offset] = rgb[2];
        image[offset + 1] = rgb[1];
        image[offset + 2] = rgb[0];
    }
}

fs.mkdirSync(output, { recursive: true });
fs.mkdirSync(resource, { recursive: true });
fs.writeFileSync(path.join(output, "winter_coliseum.tga"), image);
fs.writeFileSync(path.join(output, "winter_coliseum.vmat"), `"Layer0"
{
    "Shader" "ui.vfx"
    "F_TRANSLUCENT" "0"
    "Texture" "materials/overviews/winter_coliseum.tga"
}
`);
fs.writeFileSync(path.join(resource, "winter_coliseum.txt"), `"winter_coliseum"
{
    "material" "materials/overviews/winter_coliseum.vmat"
    "pos_x" "-${extent}"
    "pos_y" "${extent}"
    "scale" "${2 * extent / overviewUnits}"
}
`);

