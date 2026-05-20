"""Seed demo data for local development."""

from __future__ import annotations

from datetime import datetime, timedelta

from alembic import op
import sqlalchemy as sa
from passlib.context import CryptContext

# revision identifiers, used by Alembic.
revision = "20260420110311"
down_revision = None
branch_labels = None
depends_on = None

_pwd_context = CryptContext(schemes=["argon2"], deprecated="auto")

TRAINER_LOGIN = "coach_rocket"
TRAINER_PASSWORD = "Coach2026"
PRIMARY_TRAINEE_LOGIN = "meal_hero"
PRIMARY_TRAINEE_PASSWORD = "MealHero2026"


def _hash_password(password: str) -> str:
    return _pwd_context.hash(password.encode("utf-8"))


def _ensure_tables_exist(bind: sa.Connection) -> None:
    inspector = sa.inspect(bind)
    existing_tables = set(inspector.get_table_names())
    required_tables = {"user", "post"}

    if not required_tables.issubset(existing_tables):
        raise RuntimeError(
            "Tables 'user' and 'post' must already exist. "
            "Start FastAPI once so lifespan creates them, then rerun this migration."
        )


def _build_primary_post(index: int) -> dict[str, object]:
    meal_types = [
        "Курица терияки с рисом",
        "Омлет с зеленью и тостом",
        "Творог с ягодами и орехами",
        "Гречка с индейкой и овощами",
        "Лосось с булгуром",
        "Паста с тунцом и шпинатом",
        "Салат с киноа и курицей",
        "Запечённый картофель с говядиной",
    ]
    contexts = [
        "после утренней тренировки",
        "как обед перед парами",
        "после долгой прогулки",
        "перед вечерним залом",
        "в спокойный выходной",
        "после рабочего созвона",
        "между делами в городе",
        "после пробежки в парке",
    ]
    additions = [
        "Добавил свежие овощи и воду вместо сладкого напитка.",
        "Сделал порцию умеренной и без лишних соусов.",
        "Готовил дома, чтобы не сорваться на доставку.",
        "Проверяю, как такая тарелка держит сытость.",
        "Старался оставить нормальный баланс белков и углеводов.",
        "В этот раз ел медленно и без перекусов после.",
        "Выбрал понятный состав без случайных сладостей.",
        "Добавил гарнир, чтобы не добирать потом печеньем.",
    ]

    meal = meal_types[index % len(meal_types)]
    return {
        "title": meal,
        "description": (
            f"{meal} {contexts[index % len(contexts)]}. "
            f"{additions[index % len(additions)]}"
        ),
        "energy_value": 360 + (index % 9) * 55,
        "picture": None,
        "trainer_comment": None,
        "trainer_grade": None,
        "is_viewed": False,
    }


def _build_extra_post(login: str, index: int) -> dict[str, object]:
    variants = {
        "green_sprint": [
            ("Йогурт с гранолой", "Лёгкий завтрак перед учёбой."),
            ("Тёплый салат с курицей", "Обед без тяжести после прогулки."),
        ],
        "iron_fork": [
            ("Стейк с печёными овощами", "Плотный ужин после силовой."),
            ("Рис с тунцом и огурцом", "Собрал быстрый контейнер на работу."),
            ("Овсянка с бананом", "Ранний завтрак перед дорогой."),
        ],
        "fit_citrus": [
            ("Сырники без сахара", "Домашний завтрак с ягодами."),
            ("Рыба с пюре из цветной капусты", "Спокойный ужин дома."),
        ],
        "meal_rider": [
            ("Домашняя шаурма", "Сделал более аккуратную версию фастфуда."),
            ("Паста с курицей", "Обед после долгой поездки."),
            ("Творог и яблоко", "Быстрый перекус без сладостей."),
        ],
        "calm_protein": [
            ("Греческий салат и яйца", "Лёгкий ужин без переедания."),
            ("Киноа с овощами", "Обед в офисе из контейнера."),
        ],
        "bulk_mode": [
            ("Рис с котлетами", "Большая порция после тренировки."),
            ("Макароны с индейкой", "Набираю калории без мусорной еды."),
        ],
        "salad_flash": [
            ("Боул с креветками", "Свежий обед с нормальной сытостью."),
            ("Суп-пюре и тост", "Спокойный ужин перед сном."),
        ],
        "core_blaze": [
            ("Бурый рис и говядина", "Подготовил еду на день."),
            ("Омлет с сыром", "Завтрак перед встречами."),
            ("Творожный десерт", "Перекус вместо печенья."),
        ],
        "fresh_pulse": [
            ("Сэндвич с индейкой", "Быстрый вариант на выход из дома."),
            ("Овощное рагу с курицей", "Ужин после спокойного дня."),
        ],
    }
    title, description = variants[login][index]
    return {
        "title": title,
        "description": description,
        "energy_value": 320 + index * 70,
        "picture": None,
        "trainer_comment": None,
        "trainer_grade": None,
        "is_viewed": False,
    }


def upgrade() -> None:
    bind = op.get_bind()
    _ensure_tables_exist(bind)

    now = datetime.utcnow()

    trainer_id = bind.execute(
        sa.text(
            """
            INSERT INTO "user" (
                role, login, password, name, surname, age, weight, height,
                avatar, trainer_id, created_at, last_updated_at
            ) VALUES (
                :role, :login, :password, :name, :surname, :age, :weight, :height,
                :avatar, :trainer_id, :created_at, :last_updated_at
            )
            RETURNING id
            """
        ),
        {
            "role": "trainer",
            "login": TRAINER_LOGIN,
            "password": _hash_password(TRAINER_PASSWORD),
            "name": "Rocket",
            "surname": "Coach",
            "age": 36,
            "weight": None,
            "height": None,
            "avatar": None,
            "trainer_id": None,
            "created_at": now,
            "last_updated_at": now,
        },
    ).scalar_one()

    trainees = [
        {
            "login": PRIMARY_TRAINEE_LOGIN,
            "password": PRIMARY_TRAINEE_PASSWORD,
            "name": "Max",
            "surname": "Powermeal",
            "age": 24,
            "weight": 84,
            "height": 182,
        },
        {
            "login": "green_sprint",
            "password": "Green2026",
            "name": "Lena",
            "surname": "Sprint",
            "age": 22,
            "weight": 59,
            "height": 168,
        },
        {
            "login": "iron_fork",
            "password": "Iron2026",
            "name": "Ivan",
            "surname": "Forkin",
            "age": 28,
            "weight": 91,
            "height": 188,
        },
        {
            "login": "fit_citrus",
            "password": "Citrus2026",
            "name": "Alina",
            "surname": "Sun",
            "age": 26,
            "weight": 63,
            "height": 171,
        },
        {
            "login": "meal_rider",
            "password": "Rider2026",
            "name": "Artem",
            "surname": "Rider",
            "age": 30,
            "weight": 87,
            "height": 180,
        },
        {
            "login": "calm_protein",
            "password": "Protein2026",
            "name": "Nika",
            "surname": "Stone",
            "age": 27,
            "weight": 57,
            "height": 166,
        },
        {
            "login": "bulk_mode",
            "password": "Bulk2026",
            "name": "Oleg",
            "surname": "Massov",
            "age": 31,
            "weight": 96,
            "height": 190,
        },
        {
            "login": "salad_flash",
            "password": "Flash2026",
            "name": "Mira",
            "surname": "Leaf",
            "age": 23,
            "weight": 54,
            "height": 164,
        },
        {
            "login": "core_blaze",
            "password": "Blaze2026",
            "name": "Denis",
            "surname": "Corev",
            "age": 29,
            "weight": 78,
            "height": 176,
        },
        {
            "login": "fresh_pulse",
            "password": "Pulse2026",
            "name": "Sofia",
            "surname": "Fresh",
            "age": 25,
            "weight": 61,
            "height": 169,
        },
    ]

    trainee_ids: dict[str, int] = {}
    for index, trainee in enumerate(trainees, start=1):
        created_at = now + timedelta(minutes=index)
        trainee_ids[trainee["login"]] = bind.execute(
            sa.text(
                """
                INSERT INTO "user" (
                    role, login, password, name, surname, age, weight, height,
                    avatar, trainer_id, created_at, last_updated_at
                ) VALUES (
                    :role, :login, :password, :name, :surname, :age, :weight, :height,
                    :avatar, :trainer_id, :created_at, :last_updated_at
                )
                RETURNING id
                """
            ),
            {
                "role": "trainee",
                "login": trainee["login"],
                "password": _hash_password(trainee["password"]),
                "name": trainee["name"],
                "surname": trainee["surname"],
                "age": trainee["age"],
                "weight": trainee["weight"],
                "height": trainee["height"],
                "avatar": None,
                "trainer_id": trainer_id,
                "created_at": created_at,
                "last_updated_at": created_at,
            },
        ).scalar_one()

    primary_trainee_id = trainee_ids[PRIMARY_TRAINEE_LOGIN]

    for index in range(40):
        created_at = now + timedelta(hours=index)
        payload = _build_primary_post(index)
        bind.execute(
            sa.text(
                """
                INSERT INTO post (
                    title, description, energy_value, picture,
                    trainer_comment, trainer_grade, is_viewed,
                    user_id, created_at, last_updated_at
                ) VALUES (
                    :title, :description, :energy_value, :picture,
                    :trainer_comment, :trainer_grade, :is_viewed,
                    :user_id, :created_at, :last_updated_at
                )
                """
            ),
            {
                **payload,
                "user_id": primary_trainee_id,
                "created_at": created_at,
                "last_updated_at": created_at,
            },
        )

    extra_post_plan = {
        "green_sprint": 2,
        "iron_fork": 3,
        "fit_citrus": 2,
        "meal_rider": 3,
        "calm_protein": 2,
        "bulk_mode": 2,
        "salad_flash": 2,
        "core_blaze": 3,
        "fresh_pulse": 2,
    }

    for login, post_count in extra_post_plan.items():
        trainee_id = trainee_ids[login]
        for index in range(post_count):
            created_at = now + timedelta(days=index + 1, minutes=trainee_id)
            payload = _build_extra_post(login, index)
            bind.execute(
                sa.text(
                    """
                    INSERT INTO post (
                        title, description, energy_value, picture,
                        trainer_comment, trainer_grade, is_viewed,
                        user_id, created_at, last_updated_at
                    ) VALUES (
                        :title, :description, :energy_value, :picture,
                        :trainer_comment, :trainer_grade, :is_viewed,
                        :user_id, :created_at, :last_updated_at
                    )
                    """
                ),
                {
                    **payload,
                    "user_id": trainee_id,
                    "created_at": created_at,
                    "last_updated_at": created_at,
                },
            )


def downgrade() -> None:
    bind = op.get_bind()
    user_table = sa.table("user", sa.column("login", sa.String()))

    trainee_logins = [
        PRIMARY_TRAINEE_LOGIN,
        "green_sprint",
        "iron_fork",
        "fit_citrus",
        "meal_rider",
        "calm_protein",
        "bulk_mode",
        "salad_flash",
        "core_blaze",
        "fresh_pulse",
    ]

    bind.execute(
        sa.delete(user_table).where(user_table.c.login.in_(trainee_logins))
    )
    bind.execute(
        sa.delete(user_table).where(user_table.c.login == TRAINER_LOGIN)
    )
