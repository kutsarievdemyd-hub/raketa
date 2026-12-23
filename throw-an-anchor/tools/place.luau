local fs=require("@lune/fs") local rb=require("@lune/roblox") local S="/home/user/raketa/throw-an-anchor/"
local g=rb.Instance.new("DataModel") local RS=g:GetService("ReplicatedStorage")
local function n(c,name,p) local o=rb.Instance.new(c) o.Name=name o.Parent=p return o end
local M=n("Folder","AnchorModules",RS) for _,k in {"Islands","IslandData","Kit","Reveal"} do n("ModuleScript",k,M).Source=fs.readFile(S.."src/"..k..".lua") end
n("BindableEvent","PlayReveal",RS) n("Folder","IslandModels",RS)
local sp=n("StarterPlayerScripts","StarterPlayerScripts",g:GetService("StarterPlayer")) n("LocalScript","RevealClient",sp).Source=fs.readFile(S.."src/RevealClient.lua")
local b=n("SpawnLocation","Spawn",g:GetService("Workspace")) b.Size=rb.Vector3.new(60,2,60) b.Anchored=true b.CFrame=rb.CFrame.new(0,0,0) b.Color=rb.Color3.fromHex("b98a5a") b.Material=rb.Enum.Material.WoodPlanks
fs.writeFile(S.."place/AnchorRevealTest.rbxl",rb.serializePlace(g))
local h=rb.deserializePlace(fs.readFile(S.."place/AnchorRevealTest.rbxl")) for _,d in h:GetDescendants() do if d:IsA("LuaSourceContainer") then print(d:GetFullName(),#d.Source) end end
