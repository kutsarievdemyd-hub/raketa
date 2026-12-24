-- збирає готове місце: усі скрипти вже на своїх місцях, лишається імпортувати 12 файлів моделей
local fs=require("@lune/fs") local rb=require("@lune/roblox") local S="/home/user/raketa/throw-an-anchor/"
local g=rb.Instance.new("DataModel") local RS=g:GetService("ReplicatedStorage")
local function n(c,name,p) local o=rb.Instance.new(c) o.Name=name o.Parent=p return o end
local function src(f) return fs.readFile(S.."src/"..f..".lua") end
local M=n("Folder","AnchorModules",RS) for _,k in {"Config","Islands","IslandData","Harbor","Kit","Fx","Reveal","Throw","Storm","Map","Show","Epic"} do n("ModuleScript",k,M).Source=src(k) end
n("Folder","IslandModels",RS)
n("Script","Server",g:GetService("ServerScriptService")).Source=src("Server")
local SP=g:GetService("StarterPlayer") n("LocalScript","Client",n("StarterPlayerScripts","StarterPlayerScripts",SP)).Source=src("Client") n("StarterCharacterScripts","StarterCharacterScripts",SP)
local ws=g:GetService("Workspace") pcall(function() ws.StreamingEnabled=false end)
g:GetService("Players") local li=g:GetService("Lighting") print("Technology",pcall(function() li.Technology=rb.Enum.Technology.Future end))
fs.writeFile(S.."place/ThrowAnAnchor.rbxl",rb.serializePlace(g))
local h=rb.deserializePlace(fs.readFile(S.."place/ThrowAnAnchor.rbxl")) for _,d in h:GetDescendants() do if d:IsA("LuaSourceContainer") then print(d:GetFullName(),d.ClassName,#d.Source,d.Source==src(d.Name)) end end print("Streaming",h:GetService("Workspace").StreamingEnabled)
