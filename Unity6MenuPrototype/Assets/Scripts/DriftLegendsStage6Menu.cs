using System;
using System.IO;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

[Serializable]
public class DriftLegendsSaveData
{
    public string nickname = "ИГРОК";
    public int money = 10000;
    public int stars = 0;
    public int level = 1;
    public int experience = 0;
    public int selectedCar = 0;
    public int selectedMap = 0;
    public int engineLevel = 0;
    public int handlingLevel = 0;
    public int gripLevel = 0;
    public string lastDailyRewardDate = "";
    public bool[] ownedCars = new bool[] { true, false, false, false };
}

public sealed class DriftLegendsGameData : MonoBehaviour
{
    public static DriftLegendsGameData Instance { get; private set; }
    public DriftLegendsSaveData Data { get; private set; }
    public string SavePath => Path.Combine(Application.persistentDataPath, "drift_legends_save.json");

    private void Awake()
    {
        if (Instance != null && Instance != this) { Destroy(gameObject); return; }
        Instance = this;
        Load();
    }

    public void Load()
    {
        try
        {
            if (File.Exists(SavePath))
                Data = JsonUtility.FromJson<DriftLegendsSaveData>(File.ReadAllText(SavePath));
        }
        catch (Exception e) { Debug.LogWarning("DRIFT LEGENDS: save load failed: " + e.Message); }

        if (Data == null) Data = new DriftLegendsSaveData();
        if (Data.ownedCars == null || Data.ownedCars.Length != 4)
            Data.ownedCars = new bool[] { true, false, false, false };
        Data.ownedCars[0] = true;
        Data.money = Mathf.Max(0, Data.money);
        Data.stars = Mathf.Max(0, Data.stars);
    }

    public void Save()
    {
        try
        {
            string json = JsonUtility.ToJson(Data, true);
            string temp = SavePath + ".tmp";
            File.WriteAllText(temp, json);
            if (File.Exists(SavePath)) File.Delete(SavePath);
            File.Move(temp, SavePath);
        }
        catch (Exception e) { Debug.LogError("DRIFT LEGENDS: save failed: " + e.Message); }
    }

    public bool Spend(int amount)
    {
        if (amount < 0 || Data.money < amount) return false;
        Data.money -= amount; Save(); return true;
    }

    public void AddMoney(int amount) { Data.money += Mathf.Max(0, amount); Save(); }
}

[DefaultExecutionOrder(150)]
public sealed class DriftLegendsStage6Menu : MonoBehaviour
{
    private static readonly string[] CarNames = { "NIGHT RUNNER S13", "KITSUNE R34", "ZERO GT86", "SHOGUN RX-7" };
    private static readonly int[] CarPrices = { 0, 18000, 32000, 46000 };
    private static readonly string[] MapNames = { "TOKYO NIGHT", "INDUSTRIAL DOCKS", "MOUNTAIN PASS" };
    private static readonly string[] MapDescriptions =
    {
        "Ночной город, мокрый асфальт и неоновые улицы.",
        "Промышленная зона, широкие площадки и контейнеры.",
        "Горный серпантин, повороты и перепады высот."
    };

    private DriftLegendsGameData data;
    private GameObject overlay;
    private RectTransform content;
    private TMP_FontAsset font;
    private TextMeshProUGUI titleText;
    private TextMeshProUGUI walletText;
    private TextMeshProUGUI infoText;
    private int screenIndex;
    private int rowIndex;
    private DriftLegendsPerformanceSettings performance;

    private void Start()
    {
        data = GetComponent<DriftLegendsGameData>();
        if (data == null) data = gameObject.AddComponent<DriftLegendsGameData>();
        performance = GetComponent<DriftLegendsPerformanceSettings>();
        if (performance == null)
            performance = gameObject.AddComponent<DriftLegendsPerformanceSettings>();
        font = GetComponentInChildren<TMP_Text>(true)?.font;
        if (font == null) font = TMP_Settings.defaultFontAsset;

        CreateOverlay();
        HookMainMenuButtons();
        RefreshHeader();
    }

    private void HookMainMenuButtons()
    {
        foreach (var button in GetComponentsInChildren<Button>(true))
        {
            string n = button.gameObject.name;
            Action action = null;
            if (n == "Начать гонку") action = ShowRaceReady;
            else if (n == "Гараж") action = ShowGarage;
            else if (n == "Тюнинг") action = ShowTuning;
            else if (n == "Кейсы") action = ShowCases;
            else if (n == "Выбор карт") action = ShowMaps;
            else if (n == "Настройки") action = ShowSettings;
            else if (n == "Выход") action = ShowExit;
            else if (n == "Money") action = ShowMoney;
            else if (n == "Stars") action = ShowStars;
            else if (n == "Discord") action = ShowCommunity;

            if (action == null) continue;
            button.onClick.RemoveAllListeners();
            button.onClick.AddListener(() => action());
        }
    }

    private void CreateOverlay()
    {
        var canvas = GetComponentInChildren<Canvas>();
        if (canvas == null) return;

        overlay = new GameObject("Stage6 Functional Menu", typeof(RectTransform), typeof(Image));
        overlay.transform.SetParent(canvas.transform, false);
        var full = overlay.GetComponent<RectTransform>();
        full.anchorMin = Vector2.zero; full.anchorMax = Vector2.one;
        full.offsetMin = Vector2.zero; full.offsetMax = Vector2.zero;
        overlay.GetComponent<Image>().color = new Color(.008f, .005f, .02f, .94f);

        var panel = MakeRect("Functional panel", overlay.transform, new Vector2(.5f, .5f),
            new Vector2(.5f, .5f), Vector2.zero, new Vector2(1080, 760),
            new Color(.045f, .025f, .085f, .98f));

        titleText = MakeText("Panel title", panel, "DRIFT LEGENDS", 42,
            new Vector2(.5f, 1f), new Vector2(0, -28), new Vector2(980, 65),
            TextAlignmentOptions.Center, new Color(.93f, .8f, 1f));
        walletText = MakeText("Wallet", panel, "", 22, new Vector2(1f, 1f),
            new Vector2(-32, -28), new Vector2(300, 45),
            TextAlignmentOptions.Right, new Color(.55f, .9f, 1f));
        infoText = MakeText("Panel info", panel, "", 20, new Vector2(.5f, 1f),
            new Vector2(0, -100), new Vector2(940, 58),
            TextAlignmentOptions.Center, new Color(.78f, .75f, .86f));

        var contentObject = new GameObject("Dynamic content", typeof(RectTransform));
        contentObject.transform.SetParent(panel, false);
        content = contentObject.GetComponent<RectTransform>();
        content.anchorMin = new Vector2(.5f, 1f); content.anchorMax = new Vector2(.5f, 1f);
        content.pivot = new Vector2(.5f, 1f); content.anchoredPosition = new Vector2(0, -178);
        content.sizeDelta = new Vector2(940, 440);

        MakeButton(panel, "BACK", new Vector2(.5f, 0f), new Vector2(0, 34),
            new Vector2(310, 62), BackToMain, true);
        overlay.SetActive(false);
    }

    private void Open(string title, string info)
    {
        if (overlay == null) return;
        screenIndex++;
        rowIndex = 0;
        titleText.text = title;
        infoText.text = info;
        RefreshHeader();
        ClearContent();
        overlay.SetActive(true);
    }

    private void RefreshHeader()
    {
        if (walletText != null && data != null)
            walletText.text = "$ " + data.Data.money.ToString("N0") + "     ★ " + data.Data.stars;
    }

    private void ClearContent()
    {
        for (int i = content.childCount - 1; i >= 0; i--)
            Destroy(content.GetChild(i).gameObject);
    }

    private void AddRow(string label, string detail, Action action, bool primary = false)
    {
        float y = -rowIndex++ * 76f;
        var row = MakeButton(content, label, new Vector2(.5f, 1f),
            new Vector2(0, y), new Vector2(900, 62), action, primary);
        var mainLabel = row.transform.Find("Button label")?.GetComponent<TextMeshProUGUI>();
        if (mainLabel != null)
        {
            var labelRect = mainLabel.rectTransform;
            labelRect.anchorMin = new Vector2(0f, .5f); labelRect.anchorMax = new Vector2(1f, .5f);
            labelRect.pivot = new Vector2(0f, .5f); labelRect.anchoredPosition = new Vector2(20f, 0f);
            labelRect.sizeDelta = new Vector2(-370f, 42f);
            mainLabel.alignment = TextAlignmentOptions.Left;
        }
        MakeText("Detail", row.transform, detail, 16, new Vector2(1f, .5f),
            new Vector2(-18, 0), new Vector2(330, 42), TextAlignmentOptions.Right,
            new Color(.66f, .7f, .82f));
    }

    private void AddInfo(string value)
    {
        float y = -rowIndex++ * 52f;
        MakeText("Info row", content, value, 20, new Vector2(.5f, 1f),
            new Vector2(0, y), new Vector2(900, 48), TextAlignmentOptions.Center,
            new Color(.83f, .82f, .9f));
    }

    private Button MakeButton(Transform parent, string label, Vector2 anchor, Vector2 pos,
        Vector2 size, Action click, bool primary)
    {
        var go = new GameObject(label, typeof(RectTransform), typeof(Image), typeof(Button));
        go.transform.SetParent(parent, false);
        var rect = go.GetComponent<RectTransform>();
        rect.anchorMin = anchor; rect.anchorMax = anchor; rect.pivot = new Vector2(.5f, 1f);
        rect.anchoredPosition = pos; rect.sizeDelta = size;
        var image = go.GetComponent<Image>();
        image.color = primary ? new Color(.31f, .09f, .58f, .98f) : new Color(.10f, .07f, .16f, .98f);
        var button = go.GetComponent<Button>();
        button.targetGraphic = image;
        var colors = button.colors;
        colors.highlightedColor = new Color(.48f, .18f, .78f);
        colors.pressedColor = new Color(.2f, .08f, .35f);
        button.colors = colors;
        MakeText("Button label", go.transform, label, 22, new Vector2(.5f, .5f),
            Vector2.zero, size - new Vector2(24, 8), TextAlignmentOptions.Center, Color.white);
        button.onClick.AddListener(() => click?.Invoke());
        return button;
    }

    private TextMeshProUGUI MakeText(string objectName, Transform parent, string value,
        int size, Vector2 anchor, Vector2 position, Vector2 dimensions,
        TextAlignmentOptions alignment, Color color)
    {
        var go = new GameObject(objectName, typeof(RectTransform), typeof(TextMeshProUGUI));
        go.transform.SetParent(parent, false);
        var rect = go.GetComponent<RectTransform>();
        rect.anchorMin = anchor; rect.anchorMax = anchor; rect.pivot = new Vector2(.5f, 1f);
        rect.anchoredPosition = position; rect.sizeDelta = dimensions;
        var text = go.GetComponent<TextMeshProUGUI>();
        text.font = font; text.text = value; text.fontSize = size;
        text.fontStyle = FontStyles.Bold; text.color = color; text.alignment = alignment;
        text.enableWordWrapping = true; text.raycastTarget = false;
        return text;
    }

    private RectTransform MakeRect(string name, Transform parent, Vector2 amin, Vector2 amax,
        Vector2 position, Vector2 size, Color color)
    {
        var go = new GameObject(name, typeof(RectTransform), typeof(Image));
        go.transform.SetParent(parent, false);
        var r = go.GetComponent<RectTransform>();
        r.anchorMin = amin; r.anchorMax = amax; r.pivot = new Vector2(.5f, .5f);
        r.anchoredPosition = position; r.sizeDelta = size;
        go.GetComponent<Image>().color = color;
        return r;
    }

    private void ShowGarage()
    {
        Open("ГАРАЖ", "Покупай автомобили за игровую валюту и выбирай активную машину.");
        for (int i = 0; i < CarNames.Length; i++)
        {
            int id = i;
            bool owned = data.Data.ownedCars[id];
            string state = owned ? (data.Data.selectedCar == id ? "ВЫБРАНА" : "ВЫБРАТЬ")
                : "$ " + CarPrices[id].ToString("N0");
            AddRow(CarNames[id], state, () => SelectOrBuyCar(id), owned && data.Data.selectedCar == id);
        }
        AddInfo("Все покупки сохраняются на компьютере.");
    }

    private void SelectOrBuyCar(int id)
    {
        if (!data.Data.ownedCars[id])
        {
            if (!data.Spend(CarPrices[id])) { ShowGarageMessage("НЕ ХВАТАЕТ ДЕНЕГ", "Заработай деньги в гонках (игровой режим будет добавлен отдельно)."); return; }
            data.Data.ownedCars[id] = true;
        }
        data.Data.selectedCar = id;
        data.Save();
        ShowGarage();
    }

    private void ShowGarageMessage(string title, string message)
    {
        Open(title, message);
        AddRow("НАЗАД В ГАРАЖ", "", ShowGarage, true);
    }

    private void ShowMaps()
    {
        Open("ВЫБОР ТРАСС", "Выбери локацию, на которой хочешь кататься.");
        for (int i = 0; i < MapNames.Length; i++)
        {
            int id = i;
            AddRow(MapNames[id], data.Data.selectedMap == id ? "ВЫБРАНА" : "ВЫБРАТЬ",
                () => { data.Data.selectedMap = id; data.Save(); ShowMaps(); },
                data.Data.selectedMap == id);
            AddInfo(MapDescriptions[id]);
        }
    }

    private void ShowTuning()
    {
        Open("ТЮНИНГ", "Улучшай двигатель, управляемость и сцепление. Каждый уровень стоит $ 2 500.");
        AddRow("ДВИГАТЕЛЬ · УР. " + data.Data.engineLevel, "УЛУЧШИТЬ",
            () => Upgrade(0), true);
        AddRow("УПРАВЛЯЕМОСТЬ · УР. " + data.Data.handlingLevel, "УЛУЧШИТЬ",
            () => Upgrade(1));
        AddRow("СЦЕПЛЕНИЕ · УР. " + data.Data.gripLevel, "УЛУЧШИТЬ",
            () => Upgrade(2));
        AddInfo("Улучшения сохраняются. Влияние на физику подключится вместе с гоночным режимом.");
    }

    private void Upgrade(int kind)
    {
        if (!data.Spend(2500))
        {
            Open("НЕ ХВАТАЕТ ДЕНЕГ", "Для улучшения нужно $ 2 500.");
            AddRow("НАЗАД", "", ShowTuning, true);
            return;
        }
        if (kind == 0) data.Data.engineLevel++;
        if (kind == 1) data.Data.handlingLevel++;
        if (kind == 2) data.Data.gripLevel++;
        data.Save(); ShowTuning();
    }

    private void ShowCases()
    {
        Open("КЕЙСЫ", "Обычный кейс стоит $ 1 000. Шансы: 60% / 25% / 10% / 4% / 1%.");
        AddRow("ОТКРЫТЬ КЕЙС", "$ 1 000", OpenCase, true);
        AddInfo("Награды: $500 · $1 000 · $2 000 · $5 000 · $15 000.");
        AddInfo("Шансы указаны по порядку наград.");
    }

    private void OpenCase()
    {
        if (!data.Spend(1000))
        {
            Open("НЕ ХВАТАЕТ ДЕНЕГ", "Для открытия кейса нужно $ 1 000.");
            AddRow("НАЗАД К КЕЙСАМ", "", ShowCases, true);
            return;
        }
        int roll = UnityEngine.Random.Range(0, 100);
        int reward = roll < 60 ? 500 : roll < 85 ? 1000 : roll < 95 ? 2000 : roll < 99 ? 5000 : 15000;
        data.AddMoney(reward);
        Open("КЕЙС ОТКРЫТ", "Выпало: $ " + reward.ToString("N0") + ". Баланс сохранён.");
        AddRow("ОТКРЫТЬ ЕЩЁ", "", ShowCases, true);
    }

    private void ShowRaceReady()
    {
        Open("ГОТОВ К ЗАПУСКУ", "Текущий выбор сохранён. Полноценная гоночная сцена с физикой будет отдельным следующим этапом.");
        AddInfo("АВТОМОБИЛЬ: " + CarNames[Mathf.Clamp(data.Data.selectedCar, 0, CarNames.Length - 1)]);
        AddInfo("ТРАССА: " + MapNames[Mathf.Clamp(data.Data.selectedMap, 0, MapNames.Length - 1)]);
        AddInfo("УЛУЧШЕНИЯ: двигатель " + data.Data.engineLevel +
            " · управление " + data.Data.handlingLevel + " · сцепление " + data.Data.gripLevel);
        AddRow("ВЕРНУТЬСЯ В МЕНЮ", "", BackToMain, true);
    }

    private void ShowSettings()
    {
        if (performance == null)
            performance = GetComponent<DriftLegendsPerformanceSettings>();

        Open("НАСТРОЙКИ", "Звук, качество изображения, FPS и режим экрана.");
        AddRow("ГРОМКОСТЬ: " + Mathf.RoundToInt(AudioListener.volume * 100) + "%",
            "− 10%", () =>
            {
                AudioListener.volume = Mathf.Clamp01(AudioListener.volume - .1f);
                ShowSettings();
            });
        AddRow("ГРОМКОСТЬ: " + Mathf.RoundToInt(AudioListener.volume * 100) + "%",
            "+ 10%", () =>
            {
                AudioListener.volume = Mathf.Clamp01(AudioListener.volume + .1f);
                ShowSettings();
            });
        AddRow("КАЧЕСТВО ГРАФИКИ: " + performance.QualityLabel, "СМЕНИТЬ",
            () => { performance.CycleQuality(); ShowSettings(); }, true);
        AddRow("ОГРАНИЧЕНИЕ FPS: " + performance.FpsLabel, "СМЕНИТЬ",
            () => { performance.CycleFps(); ShowSettings(); });
        AddRow("РЕЖИМ ЭКРАНА: " + performance.ScreenModeLabel, "ПЕРЕКЛЮЧИТЬ",
            () => { performance.ToggleFullscreen(); ShowSettings(); });
    }

    private void ShowMoney()
    {
        Open("ИГРОВАЯ ВАЛЮТА", "Деньги используются для покупки автомобилей и улучшений.");
        AddInfo("Баланс: $ " + data.Data.money.ToString("N0"));
        AddInfo("Валюта игровая. Реальные платежи не подключены.");
        bool claimed = data.Data.lastDailyRewardDate == DateTime.UtcNow.ToString("yyyy-MM-dd");
        AddRow(claimed ? "ЕЖЕДНЕВНЫЙ БОНУС УЖЕ ПОЛУЧЕН" : "ЗАБРАТЬ ЕЖЕДНЕВНЫЙ БОНУС",
            claimed ? "ВОЗВРАЩАЙСЯ ЗАВТРА" : "+ $ 5 000",
            ClaimDailyReward, !claimed);
        AddRow("К КЕЙСАМ", "", ShowCases);
    }

    private void ClaimDailyReward()
    {
        string today = DateTime.UtcNow.ToString("yyyy-MM-dd");
        if (data.Data.lastDailyRewardDate == today) { ShowMoney(); return; }
        data.Data.lastDailyRewardDate = today;
        data.AddMoney(5000);
        ShowMoney();
    }

    private void ShowStars()
    {
        Open("ЗВЁЗДЫ", "Премиальная валюта пока отображается в профиле.");
        AddInfo("Баланс: ★ " + data.Data.stars);
        AddInfo("Покупка звёзд и реальные платежи не подключены.");
    }

    private void ShowCommunity()
    {
        Open("СООБЩЕСТВО", "Ссылка Discord не задана в проекте, поэтому я не стал подставлять выдуманный адрес.");
        AddRow("НАЗАД", "", BackToMain, true);
    }

    private void ShowExit()
    {
        Open("ВЫЙТИ ИЗ ИГРЫ?", "Сохранить прогресс и закрыть приложение?");
        AddRow("ВЫЙТИ", "", () => { data.Save(); Application.Quit(); }, true);
        AddRow("ОСТАТЬСЯ", "", BackToMain);
    }

    private void BackToMain()
    {
        if (overlay != null) overlay.SetActive(false);
        RefreshHeader();
    }

    private void OnApplicationPause(bool paused) { if (paused && data != null) data.Save(); }
    private void OnApplicationQuit() { if (data != null) data.Save(); }
}
