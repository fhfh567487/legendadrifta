using UnityEngine;

/// <summary>
/// Stage 4 cinematic pass: camera framing, targeted neon lights and lightweight
/// atmospheric accents. Uses built-in Unity components, so no extra packages are required.
/// </summary>
[DefaultExecutionOrder(100)]
public sealed class TokyoCinematicLighting : MonoBehaviour
{
    [Range(0.5f, 1.5f)] public float exposureBrightness = 1f;
    public bool enableAtmosphere = true;

    void Start()
    {
        var cam = Camera.main;
        if (cam != null)
        {
            cam.transform.position = new Vector3(13.8f, 7.2f, -16.5f);
            cam.transform.rotation = Quaternion.LookRotation(new Vector3(-1.5f, 5.2f, 17f) - cam.transform.position);
            cam.fieldOfView = 43f;
            cam.allowHDR = true;
            cam.useOcclusionCulling = true;
        }

        RenderSettings.ambientLight = new Color(.15f, .16f, .29f) * exposureBrightness;
        RenderSettings.fog = enableAtmosphere;
        RenderSettings.fogColor = new Color(.075f, .025f, .16f);
        RenderSettings.fogDensity = .0065f;

        Spot("Car violet rim", new Vector3(-5f, 6f, -4f), new Vector3(-1f, 0f, -1.5f),
            new Color(.48f, .08f, 1f), 1500f, 28f, 58f);
        Spot("Car cool key", new Vector3(4f, 8f, -7f), new Vector3(-1f, 0f, -1f),
            new Color(.24f, .55f, 1f), 1900f, 32f, 48f);
        Spot("Torii red spotlight", new Vector3(4f, 9f, 11f), new Vector3(0f, 0f, 17f),
            new Color(1f, .035f, .06f), 2200f, 25f, 62f);
        Spot("Road purple wash", new Vector3(-9f, 12f, 5f), new Vector3(0f, 0f, 18f),
            new Color(.38f, .06f, 1f), 1700f, 36f, 75f);
        Spot("Tower cyan wash", new Vector3(12f, 13f, 34f), new Vector3(0f, 9f, 44f),
            new Color(.05f, .42f, 1f), 2400f, 40f, 48f);

        // Subtle luminous road accents add the wet-neon impression without heavy shaders.
        Strip("Violet road reflection", new Vector3(-5.4f, .035f, 3f),
            new Vector3(-3.2f, .035f, 8f), new Color(.43f, .06f, 1f));
        Strip("Cyan road reflection", new Vector3(4.5f, .04f, 8f),
            new Vector3(6.1f, .04f, 13f), new Color(.02f, .48f, 1f));
        Strip("Pink road reflection", new Vector3(-1.4f, .04f, 11f),
            new Vector3(.2f, .04f, 16f), new Color(1f, .05f, .32f));
    }

    void Spot(string label, Vector3 position, Vector3 target, Color color,
        float intensity, float range, float angle)
    {
        var go = new GameObject(label);
        go.transform.SetParent(transform, true);
        go.transform.position = position;
        go.transform.rotation = Quaternion.LookRotation(target - position);
        var light = go.AddComponent<Light>();
        light.type = LightType.Spot;
        light.color = color;
        light.intensity = intensity;
        light.range = range;
        light.spotAngle = angle;
        light.shadows = LightShadows.None;
    }

    void Strip(string label, Vector3 start, Vector3 end, Color color)
    {
        var go = GameObject.CreatePrimitive(PrimitiveType.Cube);
        go.name = label;
        go.transform.SetParent(transform, true);
        go.transform.position = (start + end) * .5f;
        go.transform.rotation = Quaternion.FromToRotation(Vector3.right, end - start);
        go.transform.localScale = new Vector3(Vector3.Distance(start, end), .025f, .16f);
        var shader = Shader.Find("HDRP/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        var material = new Material(shader) { color = color };
        material.EnableKeyword("_EMISSION");
        if (material.HasProperty("_EmissiveColor")) material.SetColor("_EmissiveColor", color * 2.2f);
        if (material.HasProperty("_EmissionColor")) material.SetColor("_EmissionColor", color * 2.2f);
        go.GetComponent<Renderer>().sharedMaterial = material;
        var collider = go.GetComponent<Collider>();
        if (collider != null) Destroy(collider);
    }
}