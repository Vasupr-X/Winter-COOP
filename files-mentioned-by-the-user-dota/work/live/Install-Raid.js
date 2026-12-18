// Windows Script Host. Updates the local test addon only.
(function () {
    var fs = new ActiveXObject("Scripting.FileSystemObject");
    var sh = new ActiveXObject("WScript.Shell");
    var addons = "D:\\SteamLibrary\\steamapps\\common\\dota 2 beta\\game\\dota_addons";
    var source = fs.GetParentFolderName(WScript.ScriptFullName) + "\\game\\dota_addons\\greevil_raid";
    var target = addons + "\\greevil_raid";
    var arena = addons + "\\dark_carnival\\maps\\arenas";
    var link = target + "\\maps\\arenas";
    function ensure(path) { if (!fs.FolderExists(path)) fs.CreateFolder(path); }
    function need(path) { if (!fs.FileExists(path)) throw new Error("Missing file: " + path); }
    function quote(path) { return '"' + path + '"'; }
    try {
        var files = ["addoninfo.txt","scripts\\npc\\npc_units_custom.txt","scripts\\vscripts\\addon_game_mode.lua","scripts\\vscripts\\raid\\perk.lua"];
        var i;
        need(target+"\\scripts\\vscripts\\raid\\run.lua");
        need(arena+"\\meadow.vpk");
        for (i=0;i<files.length;i++) need(source+"\\"+files[i]);
        ensure(target+"\\maps");
        if (!fs.FolderExists(link)) {
            var result = sh.Run('cmd.exe /d /c mklink /J ' + quote(link) + ' ' + quote(arena),0,true);
            if (result !== 0) throw new Error("Cannot create the link to Meadow.");
        }
        need(link+"\\meadow.vpk");
        var backup = fs.GetParentFolderName(WScript.ScriptFullName)+"\\Backup_"+new Date().getTime();
        ensure(backup);
        for (i=0;i<files.length;i++) {
            var current=target+"\\"+files[i];
            if (fs.FileExists(current)) fs.CopyFile(current,backup+"\\"+fs.GetFileName(current),false);
        }
        for (i=0;i<files.length;i++) {
            var src=source+"\\"+files[i],dst=target+"\\"+files[i];
            fs.CopyFile(src,dst,true);
            if(fs.GetFile(src).Size!==fs.GetFile(dst).Size) throw new Error("Check "+dst);
        }
        WScript.Echo("Raid 0.6 installed. Restart local match:\n\ndota_launch_custom_game greevil_raid arenas/meadow");
    } catch (error) {
        WScript.Echo("Raid 0.6: "+error.message);
        WScript.Quit(1);
    }
})();