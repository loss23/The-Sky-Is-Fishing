// Puts the game's icon and name on a Windows program.
// node stamp.cjs in.exe icon.ico out.exe      stamps it
// node stamp.cjs --check game.exe icon.ico    makes sure a finished game has it
const fs = require("fs");
const crypto = require("crypto");

const hash = (data) => crypto.createHash("sha1").update(Buffer.from(data)).digest("hex");

(async () => {
  const { load } = require("resedit/cjs");
  const { NtExecutable, NtExecutableResource, Data, Resource } = await load();
  const checking = process.argv[2] === "--check";
  const [source, picture, target] = process.argv.slice(checking ? 3 : 2);
  const exe = NtExecutable.from(fs.readFileSync(source), { ignoreCert: true });
  const res = NtExecutableResource.from(exe);
  const sizes = Data.IconFile.from(fs.readFileSync(picture)).icons.map((i) => i.data);
  const pixels = (icon) => hash(icon.isIcon() ? icon.generate() : icon.bin);
  const wanted = sizes.map(pixels).sort().join();
  const groups = Resource.IconGroupEntry.fromEntries(res.entries);

  if (checking) {
    if (groups.length === 0) throw new Error("no icon in " + source);
    for (const group of groups) {
      const found = group.getIconItemsFromEntries(res.entries).map(pixels).sort().join();
      if (found !== wanted) throw new Error("icon " + group.id + " is not the game's");
    }
    console.log("The game's icon is on it:", groups.map((g) => g.id + " x" + g.icons.length).join(", "));
    return;
  }

  // Windows shows the first icon it finds, so every one Godot put there is replaced.
  const spots = groups.length > 0 ? groups.map((g) => [g.id, g.lang]) : [[1, 1033]];
  for (const [id, lang] of spots) {
    Resource.IconGroupEntry.replaceIconsForResource(res.entries, id, lang, sizes);
  }
  const names = Resource.VersionInfo.fromEntries(res.entries);
  for (const info of names) {
    for (const lang of info.getAllLanguagesForStringValues()) {
      info.setStringValues(lang, {
        ProductName: "The Sky Is Fishing",
        FileDescription: "The Sky Is Fishing",
        CompanyName: "Octagon Studios",
        OriginalFilename: "The-Sky-Is-Fishing.exe",
        InternalName: "The Sky Is Fishing",
      });
    }
    info.outputToResourceEntries(res.entries);
  }
  res.outputResource(exe);
  fs.writeFileSync(target, Buffer.from(exe.generate()));
  console.log("Stamped", spots.map((s) => s[0]).join(", "));
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
