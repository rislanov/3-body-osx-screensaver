#include <metal_stdlib>
using namespace metal;
struct Uniforms {
    float4 viewport; // width, height, aspect, scale
    float4 camera; // center x, center z, opacity, fabric
    float4 style; // glow, grid, time, choreography
    float4 bodies[3];
    float4 palette[3];
};
struct Out { float4 position [[position]]; float2 uv; float3 color; float alpha; float2 world; };
float2 project(float3 p, constant Uniforms &u) {
    p.x -= u.camera.x; p.z -= u.camera.y;
    if (u.style.w > .5) {
        // Keep the whole orbit in frame, including its wings during close passes.
        float tilt = u.camera.w > .5 ? .74 : .98;
        float perspective = 1.0 / max(.5, 1.0 - p.z*.06 - p.y*.03);
        return float2(p.x/u.viewport.z, (p.y-.42)*.84-p.z*tilt) * (1.48/u.viewport.w)*perspective
             + float2(0, u.camera.w > .5 ? .08 : .03);
    }
    float perspective = 1.0 / max(.5, 1.0 - p.z*.12 - p.y*.03);
    float tilt = u.camera.w > .5 ? .58 : .86;
    return float2(p.x/u.viewport.z, p.y*.84-p.z*tilt)* (1.48/u.viewport.w)*perspective + float2(0,u.camera.w > .5 ? -.14 : -.40);
}
vertex Out fullscreen(uint id [[vertex_id]]) {
    float2 p = float2((id<<1)&2, id&2);
    Out o; o.position=float4(p*2-1,0,1); o.uv=float2(p.x,1-p.y); return o;
}
fragment float4 background(Out in [[stage_in]]) {
    float2 p = in.uv-.5;
    float v = exp(-dot(p*float2(1,1.2),p*float2(1,1.2))*3.5);
    return float4(float3(.0008,.0014,.004)+float3(.001,.0017,.004)*v,1);
}
vertex Out gridVertex(uint id [[vertex_id]], constant Uniforms &u [[buffer(0)]]) {
    const uint n = 256;
    uint cell = id/6, corner = id%6;
    constexpr uint2 offsets[6] = {uint2(0,0),uint2(1,0),uint2(0,1),uint2(1,0),uint2(1,1),uint2(0,1)};
    float2 w = (float2(uint2(cell%n,cell/n)+offsets[corner])/float(n)-.5) * u.viewport.w*4.8;
    float potential=0; float3 tint=0;
    for(uint j=0;j<3;j++) {
        float r2=dot(w-u.bodies[j].xy,w-u.bodies[j].xy);
        potential += .18*u.bodies[j].z*rsqrt(r2+.04);
        float weight=exp(-r2*.5); tint += u.palette[j].rgb*weight;
    }
    float height=-.30-1.3*(1-exp(-potential*.85));
    Out o; o.position=float4(project(float3(w.x,height,w.y),u),.5,1);
    o.world=w; o.color=float3(.12,.18,.34)+tint*.14; o.uv=0; o.alpha=height; return o;
}
fragment float4 gridFragment(Out in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {
    float2 coord=in.world / .16;
    float2 deriv=max(fwidth(coord),float2(.0001));
    float2 dist=abs(fract(coord-.5)-.5)/deriv;
    float line=1-smoothstep(.3,1.15,min(dist.x,dist.y));
    float alias=1-smoothstep(.45,1.5,max(deriv.x,deriv.y));
    float fade=exp(-dot(in.world,in.world)/(u.viewport.w*u.viewport.w*1.8));
    float edge=1-smoothstep(.65,1.05,abs(in.position.x/u.viewport.x*2-1));
    float horizon=smoothstep(-3.2,-.6,in.world.y);
    float intensity=line*alias*fade*edge*horizon*u.style.y*u.camera.z*.045;
    return float4(in.color*intensity,1);
}
struct TrailVertex { float4 point; float4 tangent; };
vertex Out trailVertex(uint id [[vertex_id]], const device TrailVertex *v [[buffer(1)]], constant Uniforms &u [[buffer(0)]]) {
    TrailVertex a=v[id];
    float2 p=project(float3(a.point.x,.42,a.point.y),u);
    float2 q=project(float3(a.tangent.x,.42,a.tangent.y),u);
    float2 d=(q-p)*u.viewport.xy;
    float2 normal=length(d)>1e-5 ? normalize(float2(-d.y,d.x)) : float2(0,1);
    float width=mix(.35,1.45,sqrt(a.point.w))*max(.65,u.viewport.y/1080.0);
    if (u.style.w > .5) width = max(1.15, width * 1.25);
    Out o; o.position=float4(p+normal*a.point.z*width*2/u.viewport.xy,0,1);
    o.uv=float2(a.point.z,0); o.alpha=a.point.w;
    uint slot=uint(a.tangent.z);
    if (slot == 0) {
        // A cool, lightly tinted contour underneath the brighter moving trails.
        float t=smoothstep(-1.5,1.5,a.point.x + .45*a.point.y);
        o.color=mix(float3(.17,.26,.46),mix(u.palette[0].rgb,u.palette[1].rgb,t),.24);
    } else {
        // Dim only the moving trails, leaving the orbit guide and star halos intact.
        o.color=u.palette[slot-1].rgb * .55;
    }
    return o;
}
fragment float4 trailFragment(Out in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {
    float aa=1-smoothstep(.2,1,abs(in.uv.x));
    return float4(in.color*aa*pow(in.alpha,1.6)*u.camera.z*1.5,1);
}
vertex Out starVertex(uint id [[vertex_id]], uint instance [[instance_id]], constant Uniforms &u [[buffer(0)]]) {
    constexpr float2 corners[6]={float2(-1,-1),float2(1,-1),float2(-1,1),float2(1,-1),float2(1,1),float2(-1,1)};
    float2 uv=corners[id];
    float2 p=project(float3(u.bodies[instance].x,.42,u.bodies[instance].y),u);
    float size=90*max(.45,u.viewport.y/1080.0);
    if (u.style.w > .5) size *= 1.25;
    // Use each star's own closest companion, in simulation units independent of zoom.
    float2 center=u.bodies[instance].xy;
    float nearDistance=min(distance(center,u.bodies[(instance+1)%3].xy),
                           distance(center,u.bodies[(instance+2)%3].xy));
    Out o; o.position=float4(p+uv*size*2/u.viewport.xy,0,1);
    o.uv=uv; o.color=u.palette[instance].rgb;
    o.alpha=1-smoothstep(.32,1.28,nearDistance);
    return o;
}
fragment float4 starFragment(Out in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {
    float r=length(in.uv);
    float core=exp(-r*r/0.0012);
    float corona=exp(-r*26)*1.28;
    float halo=exp(-r*5.5)*.135*(1-smoothstep(.65,1.,r));
    float rays=exp(-abs(in.uv.x)*230)*exp(-abs(in.uv.y)*26)+exp(-abs(in.uv.y)*230)*exp(-abs(in.uv.x)*26);
    float glow=corona*(1+.28*in.alpha)+halo*(1+.85*in.alpha)+rays*.055;
    float3 col=mix(in.color,float3(1),.5)*core*4.8 + in.color*glow*u.style.x;
    return float4(col*u.camera.z,1);
}
fragment float4 bloomHorizontal(Out in [[stage_in]], texture2d<float> source [[texture(0)]]) {
    constexpr sampler s(filter::linear,address::clamp_to_edge);
    float3 c=0; float weight=0;
    for(int i=-8;i<=8;i++) {
        float w=exp(-float(i*i)/22.0); float3 v=source.sample(s,in.uv+float2(float(i)*2/source.get_width(),0)).rgb;
        c+=max(v-.8,0.0)*w; weight+=w;
    }
    return float4(c/weight,1);
}
fragment float4 bloomVertical(Out in [[stage_in]], texture2d<float> source [[texture(0)]]) {
    constexpr sampler s(filter::linear,address::clamp_to_edge);
    float3 c=0; float weight=0;
    for(int i=-8;i<=8;i++) { float w=exp(-float(i*i)/22.0); c+=source.sample(s,in.uv+float2(0,float(i)/source.get_height())).rgb*w; weight+=w; }
    return float4(c/weight,1);
}
fragment float4 composite(Out in [[stage_in]], texture2d<float> scene [[texture(0)]], texture2d<float> bloom [[texture(1)]], constant Uniforms &u [[buffer(0)]]) {
    constexpr sampler s(filter::linear,address::clamp_to_edge);
    float3 c=scene.sample(s,in.uv).rgb+bloom.sample(s,in.uv).rgb*.5*u.style.x;
    c=c/(1+c); // preserve chroma in SDR, sRGB attachment performs encoding
    float noise=fract(sin(dot(in.position.xy,float2(12.9898,78.233)))*43758.5453)-.5;
    c+=noise/3500.;
    return float4(max(c,0.),1);
}

// The reference uses display RGB light levels and an exponential response.
// Convert the result back to linear for the sRGB render target.
float3 newYearStar(float2 p, bool gold) {
    float2 v = abs(p) / (gold ? 18.0 : 12.0);
    float r2 = dot(v, v);
    if (r2 > 144.0) return 0;
    float halo = exp(-1.4*r2) + .18*exp(-.14*r2) + .08*exp(-r2/22.0);
    halo += .45*exp(-v.y*8-v.x*.44) + .6*exp(-v.x*9-v.y*.34);
    halo += .15*(exp(-abs(v.x-v.y)*11) + exp(-(v.x+v.y)*11))*exp(-r2/6);
    return halo * (gold ? float3(1380,660,174) : float3(1100,360,90))
        + exp(-6*r2)*float3(700,800,920);
}

float3 winterSky(float2 p) {
    float3 sky = float3(2,5,16) + float3(1,17,21)*exp(-dot(p,p)/220000.);
    // One faint, deterministic star per cell. Keep the field stationary as the tree drifts.
    float2 cell = floor(p/36.);
    float3 h = fract(cell.xyx * float3(.1031,.1030,.0973));
    h += dot(h, h.yzx+33.33);
    h = fract((h.xxy+h.yzz)*h.zyx);
    float2 d = (fract(p/36.)-.15-.7*h.xy)*36.;
    float size = .35 + 1.5*h.z*h.z*h.z;
    float r2 = dot(d,d)/(size*size);
    return sky + float3(153,194,245)*(.12+.68*fract(h.x*41.))*(exp(-1.4*r2)+.18*exp(-.14*r2));
}

fragment float4 newYearFragment(Out in [[stage_in]], texture2d<float> masks [[texture(0)]],
                                constant Uniforms &u [[buffer(0)]]) {
    constexpr sampler s(filter::linear, mip_filter::linear, address::clamp_to_zero);
    float2 canvas = float2(1080,1350);
    float scale = max(canvas.x/u.viewport.x, canvas.y/u.viewport.y);
    float2 center = (in.uv-.5)*u.viewport.xy*scale;
    float t = u.style.z;
    float2 drift = float2(36*sin(t*.037), 18*(1-cos(t*.057)));
    float2 p = center + .5*canvas - drift;
    float3 m = masks.sample(s, p/canvas).rgb*2;
    float3 tree = m.r*float3(40,242,157) + m.g*float3(112,254,196) + m.b*float3(31,224,175);
    for (uint i=0; i<3; ++i) tree += newYearStar(p-u.bodies[i].xy, i==1);
    float3 sky = winterSky(center-float2(0,81));
    float3 rgb = (1-exp(-(sky+tree*u.style.x)/255.))*u.camera.z;
    float3 linearRGB = select(rgb/12.92, pow((rgb+.055)/1.055, 2.4), rgb>.04045);
    return float4(linearRGB,1);
}
