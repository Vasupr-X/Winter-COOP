const fs = require("node:fs");
const path = require("node:path");

const profileArg = process.argv.slice(2).find(a => a.startsWith("--profile="));
const profileName = profileArg ? profileArg.slice("--profile=".length) : (process.env.WC_MAP_PROFILE || "inner_3840");
const isInner3840 = profileName === "inner_3840";
const isInner5280 = profileName === "inner_5280";
const isInner = isInner3840 || isInner5280;
const enlarged = profileName === "enlarged_9000";
const S = isInner ? -120 : (enlarged ? 1500 : 0);
const courtAperture = isInner3840 ? 1920 : 2640;
const courtRimOuter = isInner3840 ? 2160 : 2880;
const scale = enlarged ? 1.5 : 1.0;

const size = 512;
const extent = isInner ? 6144 : (enlarged ? 7800 : 6200);
const overviewUnits = 1024; // Dota uses a 1024-unit reference image for overview scale.
const corner = Math.SQRT2 - 1;
const seam = (v, w) => Math.abs(v - w * Math.round(v / w));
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
        const north = y > 4000 + S && y < 5560 + S && Math.abs(x) < 1000;
        const south = y < -(4000 + S) && y > -(5900 + S) && Math.abs(x) < 1280;
        const shop = Math.abs(x) > 4000 + S && Math.abs(x) < 5560 + S && Math.abs(y) < 1000;
        let rgb = [13, 22, 32];
        if (octagon(x, y, 4288 + S) || north || south || shop) rgb = [64, 83, 106];
        if (octagon(x, y, 4000 + S)) rgb = [141, 160, 177];
        if (isInner) {
            const sq = Math.max(Math.abs(x), Math.abs(y));
            if (sq <= courtRimOuter) rgb = [86, 102, 118];
            if (sq <= courtRimOuter && sq >= courtRimOuter - 42) rgb = [42, 54, 68];
            if (sq <= courtAperture) {
                rgb = [194, 208, 220];
                const tileSeam = isInner3840
                    ? Math.min(seam(x, 480), seam(y, 480))
                    : Math.min(seam(x - 240, 480), seam(y - 240, 480));
                if (tileSeam < 16) rgb = [152, 168, 184];
                const d = Math.hypot(x, y);
                if (d < 520 && (Math.abs(d - 492) < 20 || Math.abs(d - 92) < 18)) rgb = [196, 168, 112];
            }
            if (Math.abs(sq - courtAperture) <= 44) rgb = [34, 44, 58];
            if (Math.abs(sq - courtAperture) <= 18) rgb = [196, 162, 102];
        } else {
            if (octagon(x, y, 1360 * scale)) rgb = [69, 135, 174];
            if (octagon(x, y, 1000 * scale)) rgb = [208, 221, 231];
            if (Math.min(Math.abs(x), Math.abs(y)) < 332 * scale &&
                Math.max(Math.abs(x), Math.abs(y)) >= 980 * scale &&
                Math.max(Math.abs(x), Math.abs(y)) < 1512 * scale) rgb = [175, 192, 207];
        }
        if (north && y > 4860 + S) rgb = [164, 135, 86];
        if (shop && Math.abs(x) > 4600 + S) rgb = x < 0 ? [149, 122, 91] : [104, 139, 173];
        if (south && y < -(4700 + S)) rgb = [123, 151, 170];
        if (Math.min(Math.abs(x), Math.abs(y)) < 560 &&
            Math.max(Math.abs(x), Math.abs(y)) >= 4000 + S &&
            Math.max(Math.abs(x), Math.abs(y)) <= 4288 + S) rgb = [141, 160, 177];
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
const overviewScale = 2 * extent / overviewUnits;
const overviewScaleStr = Number.isInteger(overviewScale) ? overviewScale.toFixed(1) : String(overviewScale);
fs.writeFileSync(path.join(resource, "winter_coliseum.txt"), `"winter_coliseum"
{
    "material" "materials/overviews/winter_coliseum.vmat"
    "pos_x" "-${extent}"
    "pos_y" "${extent}"
    "scale" "${overviewScaleStr}"
}
`);

