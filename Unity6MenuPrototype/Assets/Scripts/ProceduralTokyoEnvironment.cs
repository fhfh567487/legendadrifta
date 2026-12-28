using UnityEngine;
using System;

public sealed class ProceduralTokyoEnvironment : MonoBehaviour
{
    Material asphalt, concrete, red, glowRed, glass, cyan, amber, purple, pink, white, car, rubber, steel;
    void Awake(){ Build(); }
    Material M(string n,Color c,float metal=0,float smooth=.5f,bool emission=false){
        Shader s=Shader.Find("HDRP/Lit"); if(s==null)s=Shader.Find("Universal Render Pipeline/Lit"); if(s==null)s=Shader.Find("Standard");
        var m=new Material(s){name=n,color=c};
        if(m.HasProperty("_Metallic"))m.SetFloat("_Metallic",metal);
        if(m.HasProperty("_Smoothness"))m.SetFloat("_Smoothness",smooth);
        if(emission){m.EnableKeyword("_EMISSION");if(m.HasProperty("_EmissiveColor"))m.SetColor("_EmissiveColor",c*3);if(m.HasProperty("_EmissionColor"))m.SetColor("_EmissionColor",c*3);}
        return m;
    }
    GameObject C(string n,Vector3 p,Vector3 s,Material m){var o=GameObject.CreatePrimitive(PrimitiveType.Cube);o.name=n;o.transform.SetParent(transform);o.transform.position=p;o.transform.localScale=s;if(m)o.GetComponent<Renderer>().sharedMaterial=m;return o;}
    GameObject S(string n,Vector3 p,float r,Material m){var o=GameObject.CreatePrimitive(PrimitiveType.Sphere);o.name=n;o.transform.SetParent(transform);o.transform.position=p;o.transform.localScale=Vector3.one*r*2;o.GetComponent<Renderer>().sharedMaterial=m;return o;}
    GameObject Y(string n,Vector3 p,Vector3 s,Material m){var o=GameObject.CreatePrimitive(PrimitiveType.Cylinder);o.name=n;o.transform.SetParent(transform);o.transform.position=p;o.transform.localScale=s;o.GetComponent<Renderer>().sharedMaterial=m;return o;}
    void B(string n,Vector3 a,Vector3 b,float w,Material m){var o=C(n,(a+b)*.5f,new Vector3(w,w,Vector3.Distance(a,b)),m);o.transform.rotation=Quaternion.FromToRotation(Vector3.forward,b-a);}
    void Build(){
        asphalt=M("Wet asphalt",new Color(.025f,.035f,.065f),.55f,.94f);concrete=M("Concrete",new Color(.07f,.085f,.13f),.25f);
        red=M("Torii red",new Color(.62f,.018f,.035f),.3f);glowRed=M("Red neon",new Color(1,.02f,.04f),0,.5f,true);
        glass=M("Night glass",new Color(.012f,.026f,.06f),.7f,.8f);cyan=M("Cyan windows",new Color(.03f,.5f,1),0,.5f,true);
        amber=M("Amber windows",new Color(1,.25f,.04f),0,.5f,true);purple=M("Violet neon",new Color(.55f,.04f,1),0,.5f,true);
        pink=M("Sakura",new Color(1,.25f,.56f));white=M("White neon",new Color(.65f,.82f,1),0,.5f,true);
        car=M("Pearl drift coupe",new Color(.78f,.82f,.92f),.7f,.9f);rubber=M("Tyre rubber",new Color(.012f,.015f,.025f));steel=M("Steel",new Color(.17f,.21f,.3f),.8f);
        C("Main wet road",new Vector3(0,-.2f,14),new Vector3(19,.4f,62),asphalt);
        C("Left curb",new Vector3(-10,0,14),new Vector3(.7f,.5f,62),concrete);C("Right curb",new Vector3(10,0,14),new Vector3(.7f,.5f,62),concrete);
        for(int z=-12;z<47;z+=6)C("Lane marking",new Vector3(0,.03f,z),new Vector3(.13f,.04f,2.4f),white);
        for(int i=0;i<8;i++)C("Puddle neon reflection",new Vector3((i%2==0?-1:1)*(2+i%3),.02f,-8+i*7),new Vector3(2.4f,.03f,1.3f),i%2==0?purple:cyan);
        Gate(4,17);Gate(-9,33);
        C("Elevated expressway",new Vector3(-1,7.2f,24),new Vector3(24,.7f,42),steel);
        foreach(float x in new[]{-12.5f,10.5f}){C("Expressway guardrail",new Vector3(x,8,24),new Vector3(.3f,1.4f,42),concrete);foreach(float z in new[]{8f,23f,38f})C("Bridge support",new Vector3(x*.8f,3.5f,z),new Vector3(.8f,7,.8f),concrete);}
        for(int z=5;z<45;z+=5)C("Bridge violet strip",new Vector3(-1,6.8f,z),new Vector3(21,.06f,.06f),purple);
        Buildings();Tower();Tree(-8,1,7);Tree(11,10,8);Tree(-13,28,6);Lamps();Sign();Car();
        S("Moon",new Vector3(-4,24,44),3,white);
        var cam=Camera.main;if(cam==null){var g=new GameObject("Main Camera");cam=g.AddComponent<Camera>();g.tag="MainCamera";}
        cam.transform.position=new Vector3(14,7.4f,-17);cam.transform.LookAt(new Vector3(0,6,17));cam.fieldOfView=47;cam.clearFlags=CameraClearFlags.SolidColor;cam.backgroundColor=new Color(.008f,.012f,.035f);cam.farClipPlane=180;
        RenderSettings.ambientMode=UnityEngine.Rendering.AmbientMode.Flat;RenderSettings.ambientLight=new Color(.12f,.13f,.24f);RenderSettings.fog=true;RenderSettings.fogColor=new Color(.055f,.025f,.12f);RenderSettings.fogDensity=.008f;
        LightAt("Blue moon fill",new Vector3(-4,18,18),new Color(.28f,.38f,1),1800,35);LightAt("Purple city fill",new Vector3(-8,6,5),new Color(.55f,.12f,1),1200,24);LightAt("Torii red fill",new Vector3(6,7,18),new Color(1,.08f,.06f),950,18);
        var sun=new GameObject("Night directional light").AddComponent<Light>();sun.type=LightType.Directional;sun.color=new Color(.36f,.42f,1);sun.intensity=.22f;sun.transform.rotation=Quaternion.Euler(32,-25,0);
    }
    void Gate(float x,float z){foreach(float a in new[]{-3.1f,3.1f}){Y("Torii pillar",new Vector3(x+a,2.6f,z),new Vector3(.48f,5.2f,.48f),red);C("Torii foot",new Vector3(x+a,.3f,z),new Vector3(1,.6f,1),red);}C("Torii lintel",new Vector3(x,5.3f,z),new Vector3(8.1f,.48f,.65f),red);C("Torii glowing top",new Vector3(x,5.85f,z),new Vector3(9.2f,.42f,.8f),glowRed);}
    void Buildings(){var r=new System.Random(77);for(int i=0;i<12;i++){float x=i%2==0?-16-(i%3)*3:16+(i%3)*3,z=-2+i*4.5f,h=12+(float)r.NextDouble()*18,w=5+(float)r.NextDouble()*2;C("Tokyo skyscraper",new Vector3(x,h/2,z),new Vector3(w,h,5.5f),glass);for(int f=0;f<h/1.5f;f++)for(int k=0;k<3;k++)if(r.NextDouble()>.3)C("Lit window",new Vector3(x-w*.32f+k*w*.32f,.8f+f*1.45f,z-2.8f),new Vector3(.55f,.55f,.05f),r.NextDouble()<.25?amber:cyan);C("Roof trim",new Vector3(x,h+.12f,z),new Vector3(w+.2f,.25f,5.7f),steel);}}
    void Tower(){for(int y=1;y<25;y+=4){float w=4.8f*(1-y/30f);C("Tokyo tower crossbar",new Vector3(0,y,44),new Vector3(w,.22f,.24f),red);B("Tower lattice",new Vector3(-w/2,y,44),new Vector3(w/2,y+3.5f,44),.13f,red);B("Tower lattice",new Vector3(w/2,y,44),new Vector3(-w/2,y+3.5f,44),.13f,red);}B("Tower leg",new Vector3(-2.5f,0,44),new Vector3(-.25f,27,44),.3f,red);B("Tower leg",new Vector3(2.5f,0,44),new Vector3(.25f,27,44),.3f,red);}
    void Tree(float x,float z,float h){Y("Sakura trunk",new Vector3(x,h*.32f,z),new Vector3(.22f,h*.65f,.22f),concrete);var r=new System.Random((int)(x*10+z*4+100));for(int i=0;i<20;i++){float a=(float)r.NextDouble()*Mathf.PI*2,rad=.6f+(float)r.NextDouble()*1.7f;S("Sakura blossom",new Vector3(x+Mathf.Cos(a)*rad,h*.65f+(float)r.NextDouble()*1.5f,z+Mathf.Sin(a)*rad*.6f),.45f,pink);}}
    void Lamps(){for(int i=0;i<5;i++){float x=i%2==0?-8:8,z=-8+i*10;Y("Streetlamp pole",new Vector3(x,2.5f,z),new Vector3(.09f,2.5f,.09f),steel);B("Streetlamp arm",new Vector3(x,4.7f,z),new Vector3(x+(x<0?1:-1),5,z),.1f,steel);S("Lamp bulb",new Vector3(x+(x<0?1:-1),5,z),.3f,white);}}
    void Sign(){C("Tokyo neon sign backing",new Vector3(8.8f,4.2f,15),new Vector3(.25f,5.2f,1.6f),steel);C("Tokyo violet sign",new Vector3(8.62f,4.2f,14.95f),new Vector3(.08f,4.6f,1.2f),purple);}
    void Car(){var root=new GameObject("DRIFT LEGENDS hero JDM coupe");root.transform.SetParent(transform);root.transform.position=new Vector3(-1.3f,.85f,-1.8f);root.transform.rotation=Quaternion.Euler(0,10,0);Part(root,"Pearl body",new Vector3(0,.15f,0),new Vector3(2.3f,.62f,4.4f),car);Part(root,"Dark cabin",new Vector3(0,.72f,.15f),new Vector3(1.65f,.72f,2.15f),glass);Part(root,"Violet hood vinyl",new Vector3(0,.48f,-1.38f),new Vector3(1.8f,.03f,1.05f),purple);Part(root,"Rear wing",new Vector3(0,.95f,1.95f),new Vector3(2.5f,.1f,.3f),steel);foreach(float x in new[]{-1.08f,1.08f})foreach(float z in new[]{-1.35f,1.35f}){var w=Part(root,"Drift tyre",new Vector3(x,-.05f,z),new Vector3(.28f,.72f,.72f),rubber);w.transform.localRotation=Quaternion.Euler(0,0,90);}Part(root,"Front LED",new Vector3(0,.28f,-2.22f),new Vector3(1.5f,.13f,.04f),white);Part(root,"Rear neon",new Vector3(0,.3f,2.22f),new Vector3(1.5f,.12f,.04f),glowRed);}
    GameObject Part(GameObject p,string n,Vector3 pos,Vector3 size,Material m){var o=GameObject.CreatePrimitive(PrimitiveType.Cube);o.name=n;o.transform.SetParent(p.transform,false);o.transform.localPosition=pos;o.transform.localScale=size;o.GetComponent<Renderer>().sharedMaterial=m;return o;}
    void LightAt(string n,Vector3 p,Color c,float intensity,float range){var g=new GameObject(n);g.transform.SetParent(transform);g.transform.position=p;var l=g.AddComponent<Light>();l.type=LightType.Point;l.color=c;l.intensity=intensity;l.range=range;}
}