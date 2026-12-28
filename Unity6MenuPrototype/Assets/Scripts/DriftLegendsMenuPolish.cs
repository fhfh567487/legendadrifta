using System.Collections;
using TMPro;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

[DefaultExecutionOrder(200)]
public sealed class DriftLegendsMenuPolish : MonoBehaviour
{
    [SerializeField] private Color violet = new Color(0.55f, 0.20f, 1f, 1f);
    [SerializeField] private Color pink = new Color(0.84f, 0.25f, 1f, 1f);
    private AudioSource audioSource;
    private AudioClip hoverClip, clickClip;

    private void Start()
    {
        audioSource = gameObject.AddComponent<AudioSource>();
        audioSource.playOnAwake = false;
        audioSource.spatialBlend = 0f;
        audioSource.volume = 0.22f;
        hoverClip = MakeTone("UI hover", 620f, 0.045f);
        clickClip = MakeTone("UI click", 310f, 0.075f);

        foreach (var text in GetComponentsInChildren<TextMeshProUGUI>(true))
        {
            text.fontStyle |= FontStyles.Bold;
            text.characterSpacing = 1.4f;
            text.outlineWidth = 0.12f;
            text.outlineColor = new Color(0.03f, 0.01f, 0.08f, 0.9f);
            if (text.name.Contains("Logo Placeholder"))
            {
                text.text = "DRIFT\nLEGENDS";
                text.fontSize = 76;
                text.characterSpacing = 5f;
                text.color = Color.white;
            }
        }

        foreach (var image in GetComponentsInChildren<Image>(true))
        {
            if (image.name == "Logo Placeholder")
            {
                image.color = new Color(0.055f, 0.025f, 0.11f, 0.78f);
                AddAccent(image.rectTransform, "Logo neon edge", new Vector2(0f, 0f),
                    new Vector2(1f, 0f), new Vector2(0f, 0f), new Vector2(0f, 5f),
                    new Vector2(0f, 4f), pink);
            }
            else if (image.name.Contains("Profile Placeholder"))
                image.color = new Color(0.045f, 0.035f, 0.075f, 0.88f);
            else if (image.name.Contains("Placeholder") || image.name.Contains("Background"))
                image.color = new Color(0.035f, 0.025f, 0.065f, 0.72f);
        }

        foreach (var button in GetComponentsInChildren<Button>(true))
        {
            if (button.transform.parent != null &&
                button.transform.parent.name.Contains("Section Placeholder"))
                continue;

            var image = button.GetComponent<Image>();
            if (image != null)
            {
                bool main = button.name.Contains("Начать гонку");
                image.color = main
                    ? new Color(0.36f, 0.10f, 0.68f, 0.96f)
                    : new Color(0.045f, 0.035f, 0.075f, 0.91f);
            }

            var rect = button.GetComponent<RectTransform>();
            if (rect != null) rect.localRotation = Quaternion.Euler(0f, 0f, -1.2f);
            var fx = button.gameObject.AddComponent<DriftLegendsButtonFX>();
            fx.Setup(this, button, violet, pink);
            button.onClick.AddListener(PlayClick);
        }

        AddTopLine();
        AddBottomGlow();
    }

    private void AddTopLine()
    {
        var canvas = GetComponentInChildren<Canvas>();
        if (canvas == null) return;
        var line = new GameObject("Neon top accent", typeof(RectTransform), typeof(Image));
        line.transform.SetParent(canvas.transform, false);
        var r = line.GetComponent<RectTransform>();
        r.anchorMin = new Vector2(0f, 1f); r.anchorMax = new Vector2(1f, 1f);
        r.pivot = new Vector2(0.5f, 1f); r.anchoredPosition = Vector2.zero;
        r.sizeDelta = new Vector2(0f, 3f);
        line.GetComponent<Image>().color = new Color(0.72f, 0.22f, 1f, 0.8f);
        line.GetComponent<Image>().raycastTarget = false;
    }

    private void AddBottomGlow()
    {
        var canvas = GetComponentInChildren<Canvas>();
        if (canvas == null) return;
        var line = new GameObject("Neon bottom accent", typeof(RectTransform), typeof(Image));
        line.transform.SetParent(canvas.transform, false);
        var r = line.GetComponent<RectTransform>();
        r.anchorMin = new Vector2(0f, 0f); r.anchorMax = new Vector2(1f, 0f);
        r.pivot = new Vector2(0.5f, 0f); r.anchoredPosition = Vector2.zero;
        r.sizeDelta = new Vector2(0f, 2f);
        line.GetComponent<Image>().color = new Color(0.2f, 0.75f, 1f, 0.65f);
        line.GetComponent<Image>().raycastTarget = false;
    }

    private static void AddAccent(RectTransform parent, string name, Vector2 amin, Vector2 amax,
        Vector2 pivot, Vector2 position, Vector2 size, Color color)
    {
        var go = new GameObject(name, typeof(RectTransform), typeof(Image));
        go.transform.SetParent(parent, false);
        var r = go.GetComponent<RectTransform>();
        r.anchorMin = amin; r.anchorMax = amax; r.pivot = pivot;
        r.anchoredPosition = position; r.sizeDelta = size;
        go.GetComponent<Image>().color = color;
        go.GetComponent<Image>().raycastTarget = false;
    }

    internal void PlayHover()
    {
        if (audioSource != null && hoverClip != null) audioSource.PlayOneShot(hoverClip);
    }

    private void PlayClick()
    {
        if (audioSource != null && clickClip != null) audioSource.PlayOneShot(clickClip);
    }

    private static AudioClip MakeTone(string name, float frequency, float seconds)
    {
        const int rate = 22050;
        int count = Mathf.CeilToInt(rate * seconds);
        var samples = new float[count];
        for (int i = 0; i < count; i++)
        {
            float t = i / (float)rate;
            float fade = 1f - i / (float)count;
            samples[i] = Mathf.Sin(2f * Mathf.PI * frequency * t) * fade * 0.22f;
        }
        var clip = AudioClip.Create(name, count, 1, rate, false);
        clip.SetData(samples, 0);
        return clip;
    }
}

public sealed class DriftLegendsButtonFX : MonoBehaviour, IPointerEnterHandler, IPointerExitHandler,
    ISelectHandler, IDeselectHandler
{
    private DriftLegendsMenuPolish owner;
    private RectTransform rect;
    private Button button;
    private Color normal, hover;
    private Coroutine motion;
    private Vector3 baseScale = Vector3.one;

    public void Setup(DriftLegendsMenuPolish menu, Button target, Color accent, Color highlight)
    {
        owner = menu;
        button = target;
        rect = target.GetComponent<RectTransform>();
        if (rect != null) baseScale = rect.localScale;
        var image = target.GetComponent<Image>();
        normal = image != null ? image.color : Color.white;
        hover = Color.Lerp(normal, highlight, 0.45f);
    }

    public void OnPointerEnter(PointerEventData eventData) => Enter();
    public void OnSelect(BaseEventData eventData) => Enter();
    public void OnPointerExit(PointerEventData eventData) => Exit();
    public void OnDeselect(BaseEventData eventData) => Exit();

    private void Enter()
    {
        if (button == null || !button.interactable) return;
        Animate(1.035f);
        var image = button.GetComponent<Image>();
        if (image != null) image.color = hover;
        owner?.PlayHover();
    }

    private void Exit()
    {
        Animate(1f);
        var image = button != null ? button.GetComponent<Image>() : null;
        if (image != null) image.color = normal;
    }

    private void Animate(float scale)
    {
        if (rect == null) return;
        if (motion != null) StopCoroutine(motion);
        motion = StartCoroutine(ScaleTo(baseScale * scale));
    }

    private IEnumerator ScaleTo(Vector3 target)
    {
        Vector3 start = rect.localScale;
        float elapsed = 0f;
        while (elapsed < 0.12f)
        {
            elapsed += Time.unscaledDeltaTime;
            rect.localScale = Vector3.Lerp(start, target, Mathf.Clamp01(elapsed / 0.12f));
            yield return null;
        }
        rect.localScale = target;
        motion = null;
    }
}
