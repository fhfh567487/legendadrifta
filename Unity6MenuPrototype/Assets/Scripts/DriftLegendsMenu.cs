using System;
using TMPro;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

/// <summary>
/// Stage 1 greybox for the Drift Legends Unity 6 menu.
/// All geometry is made from Unity UI controls so the layout is editable,
/// scalable and ready to be skinned in later stages.
/// </summary>
public sealed class DriftLegendsMenu : MonoBehaviour
{
    private const float ReferenceWidth = 1920f;
    private const float ReferenceHeight = 1080f;

    private Canvas _canvas;
    private GameObject _sectionOverlay;
    private Button _firstMenuButton;
    private TMP_FontAsset _font;

    public void BuildNow()
    {
        if (_canvas != null)
            return;

        _font = ResolveFont();
        CreateEventSystem();

        var canvasObject = new GameObject(
            "DriftLegendsCanvas",
            typeof(RectTransform),
            typeof(Canvas),
            typeof(CanvasScaler),
            typeof(GraphicRaycaster));

        canvasObject.transform.SetParent(transform, false);

        _canvas = canvasObject.GetComponent<Canvas>();
        _canvas.renderMode = RenderMode.ScreenSpaceOverlay;
        _canvas.pixelPerfect = false;

        var scaler = canvasObject.GetComponent<CanvasScaler>();
        scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
        scaler.referenceResolution = new Vector2(ReferenceWidth, ReferenceHeight);
        scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
        scaler.matchWidthOrHeight = 0.5f;
        scaler.referencePixelsPerUnit = 100f;

        var root = canvasObject.GetComponent<RectTransform>();
        StretchToParent(root);

        CreateBackground(root);
        CreateLogo(root);
        CreateNavigation(root);
        CreateProfile(root);
        CreateCurrency(root);
        CreateDiscordAndVersion(root);
        CreateSectionOverlay(root);

        EventSystem.current?.SetSelectedGameObject(_firstMenuButton != null
            ? _firstMenuButton.gameObject
            : null);
    }

    private TMP_FontAsset ResolveFont()
    {
        if (TMP_Settings.defaultFontAsset != null)
            return TMP_Settings.defaultFontAsset;

        return Resources.Load<TMP_FontAsset>("Fonts & Materials/LiberationSans SDF");
    }

    private void CreateEventSystem()
    {
        if (GetComponentInChildren<EventSystem>(true) != null ||
            FindFirstObjectByType<EventSystem>() != null)
            return;

        var eventSystemObject = new GameObject(
            "EventSystem",
            typeof(EventSystem),
            typeof(StandaloneInputModule));

        eventSystemObject.transform.SetParent(transform, false);
    }

    private void CreateBackground(RectTransform root)
    {
        var background = CreateRect(
            "GreyboxBackground",
            root,
            Vector2.zero,
            Vector2.zero,
            new Color(0.055f, 0.055f, 0.065f, 1f));

        background.anchorMin = Vector2.zero;
        background.anchorMax = Vector2.one;
        background.offsetMin = Vector2.zero;
        background.offsetMax = Vector2.zero;

        CreateBlock(
            "3D Scene Placeholder",
            root,
            590f,
            330f,
            1120f,
            610f,
            new Color(0.12f, 0.12f, 0.14f, 0.72f),
            "ОБЛАСТЬ 3D-СЦЕНЫ\nТОКИО И АВТОМОБИЛЬ — ЭТАПЫ 2–4",
            27,
            TextAlignmentOptions.Center);
    }

    private void CreateLogo(RectTransform root)
    {
        CreateBlock(
            "Logo Placeholder",
            root,
            45f,
            75f,
            730f,
            235f,
            new Color(0.22f, 0.22f, 0.25f, 0.75f),
            "DRIFT\nLEGENDS",
            68,
            TextAlignmentOptions.Center);
    }

    private void CreateNavigation(RectTransform root)
    {
        _firstMenuButton = CreateButton(
            root, "Начать гонку", "▶   НАЧАТЬ ГОНКУ",
            95f, 380f, 535f, 100f, true,
            () => ShowSection("НАЧАТЬ ГОНКУ",
                "Заглушка этапа 1. На этапе 6 кнопка будет загружать выбранную трассу и автомобиль."));

        CreateButton(root, "Гараж", "▱   ГАРАЖ",
            100f, 490f, 490f, 75f, false,
            () => ShowSection("ГАРАЖ",
                "Здесь появится список автомобилей, покупка и выбор машины."));

        CreateButton(root, "Тюнинг", "⚒   ТЮНИНГ",
            100f, 572f, 480f, 75f, false,
            () => ShowSection("ТЮНИНГ",
                "Здесь появятся настройки цвета, винила, дисков, антикрыла и характеристик."));

        CreateButton(root, "Кейсы", "▣   КЕЙСЫ",
            100f, 654f, 470f, 75f, false,
            () => ShowSection("КЕЙСЫ",
                "Здесь появятся типы кейсов, стоимость и шансы выпадения предметов."));

        CreateButton(root, "Выбор карт", "⌖   ВЫБОР КАРТ",
            100f, 732f, 460f, 75f, false,
            () => ShowSection("ВЫБОР КАРТ",
                "Здесь появятся карточки трасс с превью и описаниями."));

        CreateButton(root, "Настройки", "⚙   НАСТРОЙКИ",
            100f, 808f, 450f, 75f, false,
            () => ShowSection("НАСТРОЙКИ",
                "Здесь появятся громкость, графика, разрешение, FPS и управление."));

        CreateButton(root, "Выход", "⇥   ВЫХОД",
            100f, 885f, 440f, 70f, false,
            () => ShowExitConfirmation());
    }

    private void CreateProfile(RectTransform root)
    {
        var panel = CreateRightTopRect(
            "Player Profile Placeholder",
            root,
            325f,
            80f,
            new Vector2(355f, 105f),
            new Color(0.22f, 0.22f, 0.25f, 0.88f));

        CreateRect(
            "Player Avatar Placeholder",
            panel,
            new Vector2(10f, -12f),
            new Vector2(78f, 78f),
            new Color(0.34f, 0.34f, 0.37f, 1f));

        CreateText(
            "Avatar Text",
            panel,
            "А",
            42,
            Color.white,
            TextAlignmentOptions.Center,
            new Vector2(10f, -12f),
            new Vector2(78f, 78f));

        CreateText(
            "Player Nickname",
            panel,
            "ИГРОК",
            24,
            Color.white,
            TextAlignmentOptions.Left,
            new Vector2(100f, -8f),
            new Vector2(230f, 28f));

        CreateText(
            "Player Level",
            panel,
            "УРОВЕНЬ 1",
            17,
            new Color(0.85f, 0.85f, 0.88f),
            TextAlignmentOptions.Left,
            new Vector2(100f, -38f),
            new Vector2(230f, 22f));

        CreateRect(
            "XP Bar Background",
            panel,
            new Vector2(100f, -69f),
            new Vector2(225f, 12f),
            new Color(0.08f, 0.08f, 0.09f, 1f));

        CreateRect(
            "XP Bar Empty Fill Placeholder",
            panel,
            new Vector2(100f, -69f),
            new Vector2(8f, 12f),
            new Color(0.55f, 0.55f, 0.58f, 1f));

        CreateText(
            "XP Text",
            panel,
            "ОПЫТ  0 / 100",
            12,
            new Color(0.82f, 0.82f, 0.85f),
            TextAlignmentOptions.Left,
            new Vector2(100f, -83f),
            new Vector2(230f, 16f));
    }

    private void CreateCurrency(RectTransform root)
    {
        CreateRightTopButton(
            root, "Money", "$ 10 000        +",
            50f, 75f, 245f, 50f, false,
            () => ShowSection("МАГАЗИН ДЕНЕГ",
                "Окно магазина будет подключено на этапе 6. Стартовый баланс: $10 000."));

        CreateRightTopButton(
            root, "Stars", "★  0                 +",
            50f, 132f, 245f, 50f, false,
            () => ShowSection("МАГАЗИН ЗВЁЗД",
                "Окно пополнения звёзд будет подключено на этапе 6. Стартовый баланс: 0."));
    }

    private void CreateDiscordAndVersion(RectTransform root)
    {
        CreateBottomLeftButton(
            root, "Discord", "◈   ПРИСОЕДИНИТЬСЯ К DISCORD",
            55f, 20f, 550f, 70f, false,
            () => ShowSection("DISCORD",
                "На следующем этапе сюда будет добавлена ссылка-приглашение сообщества."));

        var versionRect = CreateAnchoredRect(
            "Version",
            root,
            new Vector2(1f, 0f),
            new Vector2(1f, 0f),
            new Vector2(1f, 0f),
            new Vector2(-15f, 15f),
            new Vector2(90f, 30f),
            new Color(0.22f, 0.22f, 0.25f, 0.75f));

        CreateText(
            "Version Label",
            versionRect,
            "v1.0.0",
            15,
            Color.white,
            TextAlignmentOptions.Center,
            Vector2.zero,
            new Vector2(90f, 30f));
    }

    private void CreateSectionOverlay(RectTransform root)
    {
        _sectionOverlay = new GameObject(
            "Section Placeholder Overlay",
            typeof(RectTransform),
            typeof(Image));

        _sectionOverlay.transform.SetParent(root, false);
        var overlayRect = _sectionOverlay.GetComponent<RectTransform>();
        overlayRect.anchorMin = Vector2.zero;
        overlayRect.anchorMax = Vector2.one;
        overlayRect.offsetMin = Vector2.zero;
        overlayRect.offsetMax = Vector2.zero;
        _sectionOverlay.GetComponent<Image>().color = new Color(0f, 0f, 0f, 0.78f);

        var panel = CreateRect(
            "Section Placeholder Panel",
            overlayRect,
            new Vector2(690f, -300f),
            new Vector2(850f, 460f),
            new Color(0.18f, 0.18f, 0.20f, 1f));

        CreateText(
            "Section Title",
            panel,
            "РАЗДЕЛ",
            40,
            Color.white,
            TextAlignmentOptions.Center,
            new Vector2(30f, -30f),
            new Vector2(790f, 80f));

        CreateText(
            "Section Description",
            panel,
            "На этапе 1 это окно является серым макетом.\nПолная логика появится на этапе 6.",
            23,
            new Color(0.86f, 0.86f, 0.88f),
            TextAlignmentOptions.Center,
            new Vector2(60f, -145f),
            new Vector2(730f, 150f));

        CreateButton(
            panel, "Назад", "НАЗАД",
            260f, 350f, 330f, 70f, false,
            BackToMenu);

        CreateButton(
            panel, "Закрыть окно", "ЗАКРЫТЬ",
            600f, 350f, 190f, 70f, false,
            BackToMenu);

        _sectionOverlay.SetActive(false);
    }

    private Button CreateButton(
        RectTransform parent,
        string objectName,
        string label,
        float x,
        float y,
        float width,
        float height,
        bool highlighted,
        Action onClick)
    {
        return CreateAnchoredButton(
            parent,
            objectName,
            label,
            new Vector2(0f, 1f),
            new Vector2(0f, 1f),
            new Vector2(x, -y),
            new Vector2(width, height),
            highlighted,
            onClick);
    }

    private Button CreateRightTopButton(
        RectTransform parent,
        string objectName,
        string label,
        float rightMargin,
        float topMargin,
        float width,
        float height,
        bool highlighted,
        Action onClick)
    {
        return CreateAnchoredButton(
            parent,
            objectName,
            label,
            new Vector2(1f, 1f),
            new Vector2(1f, 1f),
            new Vector2(-rightMargin, -topMargin),
            new Vector2(width, height),
            highlighted,
            onClick);
    }

    private Button CreateBottomLeftButton(
        RectTransform parent,
        string objectName,
        string label,
        float leftMargin,
        float bottomMargin,
        float width,
        float height,
        bool highlighted,
        Action onClick)
    {
        return CreateAnchoredButton(
            parent,
            objectName,
            label,
            new Vector2(0f, 0f),
            new Vector2(0f, 0f),
            new Vector2(leftMargin, bottomMargin),
            new Vector2(width, height),
            highlighted,
            onClick);
    }

    private Button CreateAnchoredButton(
        RectTransform parent,
        string objectName,
        string label,
        Vector2 anchor,
        Vector2 pivot,
        Vector2 position,
        Vector2 size,
        bool highlighted,
        Action onClick)
    {
        var buttonRect = CreateAnchoredRect(
            objectName,
            parent,
            anchor,
            anchor,
            pivot,
            position,
            size,
            highlighted
                ? new Color(0.38f, 0.38f, 0.42f, 1f)
                : new Color(0.12f, 0.12f, 0.14f, 0.90f));

        var image = buttonRect.GetComponent<Image>();
        var button = buttonRect.gameObject.AddComponent<Button>();
        button.targetGraphic = image;
        button.transition = Selectable.Transition.ColorTint;
        button.navigation = new Navigation { mode = Navigation.Mode.Automatic };

        var colors = button.colors;
        colors.normalColor = highlighted
            ? new Color(0.42f, 0.42f, 0.47f, 1f)
            : new Color(0.16f, 0.16f, 0.18f, 0.92f);
        colors.highlightedColor = new Color(0.55f, 0.55f, 0.60f, 1f);
        colors.pressedColor = new Color(0.28f, 0.28f, 0.32f, 1f);
        colors.selectedColor = colors.highlightedColor;
        colors.fadeDuration = 0.12f;
        button.colors = colors;

        CreateText(
            objectName + " Label",
            buttonRect,
            label,
            highlighted ? 28 : 23,
            Color.white,
            TextAlignmentOptions.Center,
            Vector2.zero,
            new Vector2(width, height));

        button.onClick.AddListener(() => onClick?.Invoke());
        return button;
    }

    private void CreateBlock(
        string objectName,
        RectTransform parent,
        float x,
        float y,
        float width,
        float height,
        Color color,
        string label,
        int fontSize,
        TextAlignmentOptions alignment)
    {
        var rect = CreateRect(
            objectName,
            parent,
            new Vector2(x, -y),
            new Vector2(width, height),
            color);

        CreateText(
            objectName + " Label",
            rect,
            label,
            fontSize,
            Color.white,
            alignment,
            Vector2.zero,
            new Vector2(width, height));
    }

    private RectTransform CreateRightTopRect(
        string objectName,
        RectTransform parent,
        float rightMargin,
        float topMargin,
        Vector2 size,
        Color color)
    {
        return CreateAnchoredRect(
            objectName,
            parent,
            new Vector2(1f, 1f),
            new Vector2(1f, 1f),
            new Vector2(1f, 1f),
            new Vector2(-rightMargin, -topMargin),
            size,
            color);
    }

    private RectTransform CreateAnchoredRect(
        string objectName,
        RectTransform parent,
        Vector2 anchorMin,
        Vector2 anchorMax,
        Vector2 pivot,
        Vector2 position,
        Vector2 size,
        Color color)
    {
        var rectObject = new GameObject(
            objectName,
            typeof(RectTransform),
            typeof(Image));

        rectObject.transform.SetParent(parent, false);

        var rect = rectObject.GetComponent<RectTransform>();
        rect.anchorMin = anchorMin;
        rect.anchorMax = anchorMax;
        rect.pivot = pivot;
        rect.anchoredPosition = position;
        rect.sizeDelta = size;

        var image = rectObject.GetComponent<Image>();
        image.color = color;
        image.raycastTarget = true;

        return rect;
    }

    private RectTransform CreateRect(
        string objectName,
        RectTransform parent,
        Vector2 topLeftPosition,
        Vector2 size,
        Color color)
    {
        return CreateAnchoredRect(
            objectName,
            parent,
            new Vector2(0f, 1f),
            new Vector2(0f, 1f),
            new Vector2(0f, 1f),
            topLeftPosition,
            size,
            color);
    }

    private void CreateText(
        string objectName,
        RectTransform parent,
        string value,
        int fontSize,
        Color color,
        TextAlignmentOptions alignment,
        Vector2 topLeftPosition,
        Vector2 size)
    {
        var textObject = new GameObject(
            objectName,
            typeof(RectTransform),
            typeof(TextMeshProUGUI));

        textObject.transform.SetParent(parent, false);

        var rect = textObject.GetComponent<RectTransform>();
        rect.anchorMin = new Vector2(0f, 1f);
        rect.anchorMax = new Vector2(0f, 1f);
        rect.pivot = new Vector2(0f, 1f);
        rect.anchoredPosition = topLeftPosition;
        rect.sizeDelta = size;

        var text = textObject.GetComponent<TextMeshProUGUI>();
        text.text = value;
        text.font = _font;
        text.fontSize = fontSize;
        text.color = color;
        text.alignment = alignment;
        text.raycastTarget = false;
        text.enableWordWrapping = true;
        text.margin = new Vector4(10f, 6f, 10f, 6f);
    }

    private static void StretchToParent(RectTransform rect)
    {
        rect.anchorMin = Vector2.zero;
        rect.anchorMax = Vector2.one;
        rect.offsetMin = Vector2.zero;
        rect.offsetMax = Vector2.zero;
    }

    private void ShowSection(string title, string description)
    {
        if (_sectionOverlay == null)
            return;

        var titleText = _sectionOverlay.transform.Find(
            "Section Placeholder Panel/Section Title")?.GetComponent<TMP_Text>();

        var descriptionText = _sectionOverlay.transform.Find(
            "Section Placeholder Panel/Section Description")?.GetComponent<TMP_Text>();

        if (titleText != null)
            titleText.text = title;

        if (descriptionText != null)
            descriptionText.text = description;

        _sectionOverlay.SetActive(true);
        EventSystem.current?.SetSelectedGameObject(
            _sectionOverlay.transform.Find("Section Placeholder Panel/Назад")?.gameObject);
    }

    private void ShowExitConfirmation()
    {
        ShowSection(
            "ВЫЙТИ ИЗ ИГРЫ?",
            "Это подтверждение будет подключено к реальному выходу на этапе 6.\nСейчас макет останется открыт.");

        var titleText = _sectionOverlay.transform.Find(
            "Section Placeholder Panel/Section Title")?.GetComponent<TMP_Text>();

        if (titleText != null)
            titleText.text = "ВЫЙТИ ИЗ ИГРЫ?";
    }

    private void BackToMenu()
    {
        if (_sectionOverlay != null)
            _sectionOverlay.SetActive(false);

        EventSystem.current?.SetSelectedGameObject(
            _firstMenuButton != null ? _firstMenuButton.gameObject : null);
    }

    private void Update()
    {
        if (Input.GetKeyDown(KeyCode.Escape))
        {
            if (_sectionOverlay != null && _sectionOverlay.activeSelf)
                BackToMenu();
            else
                ShowExitConfirmation();
        }
    }
}
