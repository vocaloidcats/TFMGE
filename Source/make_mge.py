"""Makes the wall and the screen of TFMGE. Run it from the TFMods folder."""
import json,sys
sys.path.insert(0,"ui")
from kit import *
A="TFMGE/Assets/"
def dump(name,d): json.dump(d,open(A+name+".json","w"),indent=1)

# ---- The see-through wall: a faint yellow net that gets clearer close by ----
dump("M_Wall",{"kind":"material","package":"/TFMGE/Materials/M_Wall","domain":"surface","shadingModel":"unlit","blendMode":"translucent","twoSided":False,"shader":"M_Wall.hlsl",
    "scalars":{"Glow":1.2},"vectors":{"WallColor":[1.0,.62,.04,1.0]}})
open(A+"M_Wall.hlsl","w").write("""// Lines every metre, measured in the world, so they fit together at the corners.
//MAIN
FSurfaceOutput MainPS(FSurfaceInput In)
{
    FSurfaceOutput Out = DefaultSurfaceOutput(In);
    float3 N = abs(In.WorldNormal);
    float2 Place = (N.x > N.y ? In.WorldPosition.yz : In.WorldPosition.xz) / 100.0;
    float2 Width = max(fwidth(Place), 0.0001);
    float2 Off = abs(frac(Place - 0.5) - 0.5);
    float2 Lines = saturate(1.5 - Off / max(Width, 0.02));
    // Far away the lines would only flicker.
    float Net = max(Lines.x, Lines.y) * saturate(1.0 - max(Width.x, Width.y) * 4.0);
    float Near = saturate(1.0 - GetPixelDepth(In) / 1500.0);
    Out.Emissive = WallColor.rgb * Glow;
    // Only where there is an opening: right in front of one of the room's own walls it is not needed.
    float Open = DepthFade(In, 120.0);
    Out.Opacity = (lerp(0.10, 0.22, Near) + Net * lerp(0.35, 0.6, Near)) * Open;
    return Out;
}
""")
dump("SM_Wall",{"kind":"staticMesh","package":"/TFMGE/Meshes/SM_Wall","source":"wall.glb","scale":100.0,"collision":"box","materials":[{"$object":"/TFMGE/Materials/M_Wall.M_Wall","class":"/Script/Engine.Material"}]})

# ---- Top left corner, always there ----
def key(i,name,words): return row(f"KeyLine{i}",[size(f"KeySize{i}",cap(f"Key{i}",name,{"HorizontalAlignment":"HAlign_Left"}),44,slot=hs(0)),text(f"Meaning{i}","SO16","W100",words,slot=hs(0))],below(7))
k=box("Keys",col("KeysList",[text("KeysHead","SA20","Y100",slot=below(10)),text("KeysScore","SA32","W100",slot=below(6)),row("KeysVersusLine",[text("KeysVersus","SO20B","W100",slot=hs(0,pad(0,0,8,0))),text("KeysDevice","SO16","W50",slot=hs(0))],below(5)),
    text("KeysGoal","SO16","W75",slot=below(5)),text("KeysGun","SO16B","W75",slot=below(12)),rule("KeysRule","W10",1,below(12)),key(0,"F2","Previous spot"),key(1,"F3","Next spot")]),pad(16,16,20,9),"K50")
k["slot"]={"properties":at(0,0,EDGE,40,0,0)}
save("TFMGE","WBP_Keys",[k],"TFMGEWidget")
finish("TFMGE"); print("made")
