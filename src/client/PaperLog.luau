--!nonstrict
local YM=require(script.Parent.Yardmaster)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local W=C.copy
local label,rect,button=YM.label,YM.rect,YM.button
local green,paper,soft,dim,amber=YM.phosphor,YM.paper,YM.soft,YM.dim,YM.warning
local center=Enum.TextXAlignment.Center
local PaperLog={}
function PaperLog.draw(panel,entries,selected,choose,back,close)
 local index={}
 for _,entry in entries do index[entry.id]=entry end
 local shown=index[selected] or entries[1]
 label(panel,6,0,446,32,string.upper(W.ArchiveTitle).."    /    "..#entries.." OF 6",20,paper,true)
 button(panel,496,0,186,34,string.upper(W.ArchiveBack),back)
 button(panel,694,0,186,34,string.upper(W.Filed),close,true)
 rect(panel,5,48,875,2,dim)
 for i=1,6 do
  local found=index[i]
  local text=("%02d   %s"):format(i,string.upper(C.locations[i+1].name))
  local y=64+58*(i-1)
  local tile=button(panel,6,y,286,48,text,function() choose(i) end,shown and shown.id==i)
  tile.Name="District"..i
  if not found then
   tile.TextColor3=soft
   tile.BackgroundTransparency=.65
   tile.Interactable=false
  end
 end
 local pane=rect(panel,319,63,560,336,Color3.fromRGB(12,43,26),.2)
 YM.rim(pane,dim,1)
 if not shown then
  label(pane,12,146,536,42,string.upper(W.UnknownPaper),22,soft,false,center)
  return
 end
 label(pane,20,10,507,27,("%02d    /    %s"):format(shown.id,string.upper(C.locations[shown.id+1].name)),16,amber,true)
 local title=label(pane,20,45,520,51,shown.title,24,paper,true)
 title.TextWrapped=true
 rect(pane,20,105,516,1,dim)
 local body=label(pane,20,122,518,207,shown.body,20,green)
 body.TextWrapped=true body.TextYAlignment=Enum.TextYAlignment.Top
end
return PaperLog
