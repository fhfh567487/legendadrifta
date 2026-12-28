using UnityEngine;
using UnityEngine.UI;

/// <summary>
/// Keeps the fixed-position menu legible on wide, standard and narrow displays,
/// and fits the functional popup inside the current safe area.
/// </summary>
[DefaultExecutionOrder(310)]
public sealed class DriftLegendsResponsiveLayout : MonoBehaviour
{
    private const float ReferenceAspect = 16f / 9f;
    private const float PanelWidth = 1080f;
    private const float PanelHeight = 760f;

    private Canvas[] canvases;
    private CanvasScaler[] scalers;
    private RectTransform functionalPanel;
    private int lastWidth;
    private int lastHeight;

    private void Start()
    {
        canvases = GetComponentsInChildren<Canvas>(true);
        scalers = GetComponentsInChildren<CanvasScaler>(true);

        if (canvases.Length > 0)
            functionalPanel = canvases[0].transform.Find(
                "Stage6 Functional Menu/Functional panel") as RectTransform;

        ApplyLayout();
    }

    private void Update()
    {
        if (Screen.width == lastWidth && Screen.height == lastHeight)
            return;

        ApplyLayout();
    }

    private void ApplyLayout()
    {
        lastWidth = Screen.width;
        lastHeight = Screen.height;

        if (lastHeight <= 0 || lastWidth <= 0)
            return;

        float aspect = lastWidth / (float)lastHeight;
        float match = aspect >= ReferenceAspect ? 1f : 0f;

        if (scalers != null)
        {
            foreach (var scaler in scalers)
            {
                if (scaler == null ||
                    scaler.uiScaleMode != CanvasScaler.ScaleMode.ScaleWithScreenSize)
                    continue;

                scaler.matchWidthOrHeight = match;
            }
        }

        Canvas.ForceUpdateCanvases();

        if (functionalPanel == null)
            return;

        Canvas canvas = functionalPanel.GetComponentInParent<Canvas>();
        float scaleFactor = canvas != null ? Mathf.Max(0.01f, canvas.scaleFactor) : 1f;
        Rect safe = Screen.safeArea;

        float availableWidth = safe.width / scaleFactor;
        float availableHeight = safe.height / scaleFactor;
        float fit = Mathf.Min(
            1f,
            (availableWidth * 0.92f) / PanelWidth,
            (availableHeight * 0.92f) / PanelHeight);

        functionalPanel.localScale = Vector3.one * Mathf.Clamp(fit, 0.45f, 1f);

        Vector2 screenCenter = new Vector2(Screen.width * 0.5f, Screen.height * 0.5f);
        functionalPanel.anchoredPosition = (safe.center - screenCenter) / scaleFactor;
    }
}
