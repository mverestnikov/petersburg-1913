shader_type spatial;

// One packed texture read per opaque surface. RG = slope, B = luminance.
uniform sampler2D limestone : repeat_enable, filter_linear_mipmap;
uniform sampler2D plaster : repeat_enable, filter_linear_mipmap;
uniform sampler2D granite : repeat_enable, filter_linear_mipmap;
uniform sampler2D brick : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood : repeat_enable, filter_linear_mipmap;
uniform sampler2D metal : repeat_enable, filter_linear_mipmap;
uniform sampler2D turf : repeat_enable, filter_linear_mipmap;
uniform sampler2D canvas : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 local;
varying flat int surface_id;
varying vec3 axis_u;
varying vec3 axis_v;

void vertex(){
    surface_id=int(UV.x+.5);
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    local=VERTEX;
    vec3 n=abs(NORMAL);
    vec3 u=n.x>n.z && n.x>n.y ? vec3(0,0,1) : vec3(1,0,0);
    vec3 v=n.y>max(n.x,n.z) ? vec3(0,0,1) : vec3(0,-1,0);
    UV=vec2(dot(VERTEX,u),dot(VERTEX,v));
    axis_u=mat3(MODELVIEW_MATRIX)*u;
    axis_v=mat3(MODELVIEW_MATRIX)*v;
}

void fragment(){
    vec3 sample_rgb=vec3(.5,.5,.647);
    float strength=.29;
    float rough=.78;
    float gloss=0.;
    vec3 tint=COLOR.rgb;
    if(surface_id==0){
        sample_rgb=texture(limestone,UV*.55).rgb;
    }else if(surface_id==1){
        sample_rgb=texture(plaster,UV*.38).rgb;
        tint*=1.02+.032*sin(local.x*1.6+sin(local.y*2.7))-.16*exp(-abs(local.y)*.87);
        strength=.56;
    }else if(surface_id==2){
        sample_rgb=texture(granite,UV*.43).rgb;
        rough=.42;
    }else if(surface_id==3){
        sample_rgb=texture(brick,UV*.61).rgb;
    }else if(surface_id==4){
        sample_rgb=texture(wood,UV.yx*.64).rgb;
        rough=.44;
    }else if(surface_id==5){
        sample_rgb=texture(metal,UV*.56).rgb;
        gloss=.55;
        rough=.34;
    }else if(surface_id==6){
        sample_rgb=texture(turf,UV*.31).rgb;
        tint*=.89+.14*sin(local.x*.94+sin(local.z*1.5));
        rough=.96;
    }else if(surface_id==7){
        sample_rgb=texture(canvas,UV*1.6).rgb;
    }else if(surface_id==8 || surface_id==9){
        vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
        vec2 hit=world.xy+ray.xy*13.;
        float sky=smoothstep(12.,19.,hit.y+sin(hit.x*.41)*2.);
        vec2 grid=abs(fract(hit/vec2(3.1,3.6))-.5);
        float lights=(1.-smoothstep(.15,.26,grid.x))*(1.-smoothstep(.18,.32,grid.y));
        vec3 reflected=mix(vec3(.14,.16,.22)+.17*lights,vec3(.62,.54,.57),sky);
        if(surface_id==9){
            float curtain=.85+.09*cos(local.x*19.)+.06*sin(local.x*41.);
            if(local.y<3.6){
                // Parallax on shelves seen through the shop glazing.
                float row=fract((local.y+ray.y*.24)*1.78);
                float col=(local.x+ray.x*.23)*5.;
                float height=.25+.47*fract(sin(floor(col)*31.2)*51.);
                float stock=step(row,height)*step(.15,fract(col));
                curtain=1.1-.39*stock-.33*step(.91,row);
            }
            EMISSION=vec3(.61,.32,.115)*curtain+reflected*.23;
            tint*=.54*curtain;
        }else{
            EMISSION=reflected*(.22+.42*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.));
        }
        rough=.16;
        gloss=.24;
    }else{
        sample_rgb=texture(metal,UV*vec2(.26,1.3)).rgb;
        strength=1.5;
        rough=.18;
    }
    vec2 slope=(sample_rgb.rg-.5)*strength;
    NORMAL=normalize(NORMAL+axis_u*slope.x-axis_v*slope.y);
    float contrast=surface_id==0 ? .43 : (surface_id==1 ? .75 : 1.);
    ALBEDO=tint*mix(1.,sample_rgb.b*1.54,contrast);
    METALLIC=gloss;
    ROUGHNESS=clamp(rough+.24*(.647-sample_rgb.b),.1,1.);
}
