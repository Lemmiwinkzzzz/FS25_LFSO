LFSOStorage = {}
local S = LFSOStorage
local function checksum(s)
    local a,b = 1,0
    for i=1,#s do
        a = (a+s:byte(i))%65521
        b = (b+a)%65521
    end
    return string.format("%.0f",b*65536+a)
end
local function read(path)
    local xml = assert(XMLFile.load("lfsoRead",path,"lfso"))
    local payload = xml:getString("lfso#records")
    local sum = xml:getString("lfso#check")
    xml:delete()
    assert(payload and checksum(payload) == sum,"Invalid LFSO save")
    return payload
end
function S.load(info)
    if info.isValid == false then return nil end
    assert(info.isValid == true and info.savegameDirectory,"Unknown save state")
    local path = info.savegameDirectory.."/lfso.xml"
    if fileExists(path) then return read(path) end
    assert(not fileExists(info.savegameDirectory.."/lfsoBackup.xml"),"Missing LFSO save. Check backup.")
end
local function write(path,s)
    local xml = assert(XMLFile.create("lfsoWrite",path,"lfso"))
    xml:setString("lfso#records",s)
    xml:setString("lfso#check",checksum(s))
    xml:save()
    xml:delete()
    assert(read(path) == s,"LFSO save verification failed")
end
function S.save(folder,core)
    local records = core:save()
    local path = folder.."/lfso.xml"
    write(folder.."/lfsoBackup.xml",records)
    write(path,records)
end
