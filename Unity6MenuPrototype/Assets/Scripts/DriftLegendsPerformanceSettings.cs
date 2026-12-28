using System.Collections;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Stage 7 runtime quality controls and lightweight scene optimisation.
/// User preferences are stored separately from the career save.
/// </summary>
[DefaultExecutionOrder(300)]
public sealed class DriftLegendsPerformanceSettings : MonoBehaviour
{
    private const string QualityKey = "drift_legends_quality";
    private const string FpsKey = "drift_legends_fps";
    private const string FullscreenKey = "drift_legends_fullscreen";

    private static readonly int[] FpsOptions = { 30, 60, 120, 0 };

    public static DriftLegendsPerformanceSettings Instance { get; private set; }

    private int qualityPreset;
    private int fpsOption;
    private bool fullscreen;

    public string QualityLabel => qualityPreset == 0 ? "НИЗКАЯ" :
        qualityPreset == 1 ? "СРЕДНЯЯ" : "ВЫСОКАЯ";

    public string FpsLabel => FpsOptions[fpsOption] == 0
        ? "ЧАСТОТА МОНИТОРА"
        : FpsOptions[fpsOption] + " FPS";

    public string ScreenModeLabel => fullscreen ? "ПОЛНЫЙ ЭКРАН" : "ОКОННЫЙ";

    private void Awake()
    {
        if (Instance != null && Instance != this)
        {
            Destroy(this);
            return;
        }

        Instance = this;
        qualityPreset = Mathf.Clamp(
            PlayerPrefs.GetInt(QualityKey, GetRecommendedQuality()), 0, 2);
        fpsOption = Mathf.Clamp(PlayerPrefs.GetInt(FpsKey, 1), 0, FpsOptions.Length - 1);
        fullscreen = PlayerPrefs.GetInt(
            FullscreenKey, Screen.fullScreenMode == FullScreenMode.Windowed ? 0 : 1) == 1;

        ApplyAll();
    }

    private int GetRecommendedQuality()
    {
        int memory = SystemInfo.graphicsMemorySize;
        if (memory >= 6000) return 2;
        if (memory >= 2500) return 1;
        return 0;
    }

    public void CycleQuality()
    {
        qualityPreset = (qualityPreset + 1) % 3;
        PlayerPrefs.SetInt(QualityKey, qualityPreset);
        PlayerPrefs.Save();
        ApplyQuality();
    }

    public void CycleFps()
    {
        fpsOption = (fpsOption + 1) % FpsOptions.Length;
        PlayerPrefs.SetInt(FpsKey, fpsOption);
        PlayerPrefs.Save();
        ApplyFrameLimit();
    }

    public void ToggleFullscreen()
    {
        fullscreen = !fullscreen;
        PlayerPrefs.SetInt(FullscreenKey, fullscreen ? 1 : 0);
        PlayerPrefs.Save();
        ApplyFullscreen();
    }

    private void ApplyAll()
    {
        ApplyQuality();
        ApplyFrameLimit();
        ApplyFullscreen();
    }

    private void ApplyQuality()
    {
        string[] names = QualitySettings.names;
        if (names != null && names.Length > 0)
        {
            int index = Mathf.RoundToInt((names.Length - 1) * (qualityPreset / 2f));
            QualitySettings.SetQualityLevel(index, true);
        }

        QualitySettings.lodBias = qualityPreset == 0 ? 0.7f :
            qualityPreset == 1 ? 1f : 1.35f;
        QualitySettings.maximumLODLevel = qualityPreset == 0 ? 1 : 0;
        QualitySettings.shadowDistance = qualityPreset == 0 ? 25f :
            qualityPreset == 1 ? 45f : 70f;
    }

    private void ApplyFrameLimit()
    {
        int fps = FpsOptions[fpsOption];
        if (fps == 0)
        {
            QualitySettings.vSyncCount = 1;
            Application.targetFrameRate = -1;
        }
        else
        {
            QualitySettings.vSyncCount = 0;
            Application.targetFrameRate = fps;
        }
    }

    private void ApplyFullscreen()
    {
        Screen.fullScreenMode = fullscreen
            ? FullScreenMode.FullScreenWindow
            : FullScreenMode.Windowed;
    }

    private void Start()
    {
        StartCoroutine(OptimiseProceduralScene());
    }

    private IEnumerator OptimiseProceduralScene()
    {
        // The procedural environment builds its meshes in Awake.
        yield return null;

        var environment = GetComponent<ProceduralTokyoEnvironment>();
        if (environment == null) yield break;

        var colliders = environment.GetComponentsInChildren<Collider>(true);
        foreach (var sceneCollider in colliders)
        {
            sceneCollider.enabled = false;
            Destroy(sceneCollider);
        }

        var renderers = environment.GetComponentsInChildren<Renderer>(true);
        foreach (var sceneRenderer in renderers)
        {
            sceneRenderer.shadowCastingMode = ShadowCastingMode.Off;
            sceneRenderer.receiveShadows = false;
            sceneRenderer.lightProbeUsage = LightProbeUsage.Off;
            sceneRenderer.reflectionProbeUsage = ReflectionProbeUsage.Off;
            sceneRenderer.gameObject.isStatic = true;
        }

        if (renderers.Length > 0)
            StaticBatchingUtility.Combine(environment.gameObject);

        var camera = Camera.main;
        if (camera != null)
        {
            camera.farClipPlane = Mathf.Min(camera.farClipPlane, 130f);
            camera.useOcclusionCulling = false;
        }

        Debug.Log("DRIFT LEGENDS: stage 7 scene optimisation applied. Decorative colliders removed; static batching enabled.");
    }

    private void OnDestroy()
    {
        if (Instance == this) Instance = null;
    }
}
