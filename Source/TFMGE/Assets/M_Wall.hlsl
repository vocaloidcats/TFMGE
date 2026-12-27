// Lines every metre, measured in the world, so they fit together at the corners.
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
