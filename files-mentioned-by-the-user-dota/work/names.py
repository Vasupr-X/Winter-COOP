import struct
f=open(r"D:\SteamLibrary\steamapps\common\dota 2 beta\game\dota\pak01_dir.vpk","rb")
f.seek(28)
def s():
 a=bytearray()
 while (b:=f.read(1)) and b!=b'\0':a+=b
 return a.decode()
while (ext:=s()):
 while (path:=s()):
  while (name:=s()):
   crc,n,i,off,l,e=struct.unpack('<IHHIIH',f.read(18))
   f.read(n)
   if ext in ('vmdl_c','vpcf_c','txt','vmap_c'): print(path+'/'+name+'.'+ext)
