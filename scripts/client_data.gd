class_name ClientData
extends RefCounted

const VERSION_HISTORY_TEXT := """0.7.0
• Рефакторинг клиента и сервера: логика разделена на модули.
• Клиент разделён на сцены: лобби, игра, меню и оверлеи.
• Сеть и состояние матча вынесены в NetworkClient и MatchState.
• Авторизация, настройки и повторы вынесены в AuthClient, SettingsStore и ReplayClient.
• Удалены неактуальные участки кода.

0.6.0
• Обновление клеток после гибели и телепорта фигур.
• Пушка не стреляет через стены.
• Новый выбор центра стенки.
• Безудержное веселье: таро 23%.

0.5.0
• Уникальные долгие таро.
• Обновление клеток после ликвидации.

0.4.1
• Отступы в полях ввода.

0.4.0
• Обновлятор «Запустить.bat».
• Щиты и ликвидация на поле.
• Крупные картинки комбинаций.

0.3.0
• Таро по клеткам.
• Звук завершения хода соперника.
• Анимация перемещения фигуры.
• Таймер 3+10.
• Никнеймы и Эло в итогах.
• Комбинации с картинками.

0.2.0
• Размер стола вместо общих ячеек.
• Активные карты таро на столе.
• Эффект The Magician: стрит и флеш из 4 карт.
• Пресет «Безудержное веселье».
• Таймер 3+20 по умолчанию.

0.1.0
• Таблица лидеров.
• История версий.
• Пресеты создания матча.

0.0.0
• Базовый релиз: таро, Эло, повторы, таймер, настройки партии."""

const PIECE_SHADER_CODE := """
shader_type canvas_item;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	if (color.r > 0.93 && color.g > 0.93 && color.b > 0.93) {
		discard;
	}
	COLOR = color;
}
"""

const COMBINATION_EXAMPLES := [
	{"name": "Роял-флеш", "cards": ["spades_10", "spades_jack", "spades_queen", "spades_king", "spades_ace"]},
	{"name": "Стрит-флеш", "cards": ["hearts_9", "hearts_10", "hearts_jack", "hearts_queen", "hearts_king"]},
	{"name": "Каре", "cards": ["clubs_8", "diamonds_8", "hearts_8", "spades_8", "clubs_ace"]},
	{"name": "Фулл-хаус", "cards": ["clubs_8", "diamonds_8", "hearts_8", "clubs_7", "diamonds_7"]},
	{"name": "Флеш", "cards": ["hearts_ace", "hearts_king", "hearts_queen", "hearts_9", "hearts_4"]},
	{"name": "Стрит", "cards": ["clubs_5", "diamonds_6", "hearts_7", "spades_8", "clubs_9"]},
	{"name": "Сет", "cards": ["clubs_8", "diamonds_8", "hearts_8", "clubs_ace", "diamonds_king"]},
	{"name": "Две пары", "cards": ["clubs_8", "diamonds_8", "hearts_7", "spades_7", "clubs_ace"]},
	{"name": "Пара", "cards": ["clubs_8", "diamonds_8", "hearts_ace", "spades_king", "clubs_queen"]},
	{"name": "Старшая карта", "cards": ["hearts_ace", "spades_king", "clubs_queen", "diamonds_9", "hearts_4"]},
]

const TAROT_CHOICES := [
	"tarot_fool", "tarot_magician", "tarot_high_priestess", "tarot_empress",
	"tarot_emperor", "tarot_hierophant", "tarot_lovers", "tarot_chariot",
	"tarot_justice", "tarot_hermit", "tarot_wheel", "tarot_strength",
	"tarot_hanged_man", "tarot_death", "tarot_temperance", "tarot_devil",
	"tarot_tower", "tarot_star", "tarot_moon", "tarot_sun",
	"tarot_judgement", "tarot_world",
]

const TAROT_DESCRIPTIONS := {
	"tarot_fool": "The Fool: игрок с самой сильной покерной комбинацией проигрывает. Эффект применяется сразу, но итог меняется при подсчёте очков.",
	"tarot_magician": "The Magician: стрит и флеш собираются из 4 карт вместо 5. Это также касается стрит-флеша и роял-флеша.",
	"tarot_high_priestess": "The High Priestess: карты на поле сбрасываются, поле заново заполняется из колоды и сброса. Руки, общие карты и фигуры остаются на местах.",
	"tarot_empress": "The Empress: начинается партия в крестики-нолики. Применивший играет за X и ходит первым, результат мини-игры решает исход всей игры.",
	"tarot_emperor": "The Emperor: случайно выбирается победитель, игра сразу заканчивается.",
	"tarot_hierophant": "The Hierophant: полный возврат к началу партии — поле, руки, общие карты, колода, сброс, таро, позиции фигур и все изменения.",
	"tarot_lovers": "The Lovers: игроки меняются руками.",
	"tarot_chariot": "The Chariot: король перемещается на любую свободную клетку по выбору игрока.",
	"tarot_justice": "Justice: флеш, стрит-флеш и роял-флеш считаются по цвету (красные/чёрные), а не по одной масти.",
	"tarot_hermit": "The Hermit: в стрите разрешён пропуск одной карты. Если вариантов несколько, выбирается старший стрит.",
	"tarot_wheel": "Wheel of Fortune: обмен одной карты из своей руки на обычную карту с игрового поля.",
	"tarot_strength": "Strength: номинал выбранной карты повышается на 1. Туз становится двойкой. Можно выбрать карту на поле, в своей руке или слева.",
	"tarot_hanged_man": "The Hanged Man: номинал выбранной карты понижается на 1. Двойка становится тузом.",
	"tarot_death": "Death: вражеский король получает 1 единицу урона.",
	"tarot_temperance": "Temperance: свой король получает 1 единицу здоровья, даже сверх максимума.",
	"tarot_devil": "The Devil: создать любую карту (масть и номинал) в свободной общей ячейке.",
	"tarot_tower": "The Tower: создать стенку длиной до 2 клеток. Обычные ходы через неё блокируются, конь стенки игнорирует.",
	"tarot_star": "The Star: сменить масть выбранной общей карты на буби.",
	"tarot_moon": "The Moon: сменить масть выбранной общей карты на крести.",
	"tarot_sun": "The Sun: сменить масть выбранной общей карты на червы.",
	"tarot_judgement": "Judgement: мгновенная победа игрока, применившего карту.",
	"tarot_world": "The World: сменить масть выбранной общей карты на пики.",
}
