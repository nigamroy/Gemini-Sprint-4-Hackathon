"""Async SQLAlchemy database setup and realistic Week 4 Post-ACL demo seeder.

Automatically creates tables on lifespan startup and seeds `pat_ramesh_01`
(Ramesh Sharma, 62y — Post-ACL Week 4, Dr. Meera Nair PT) matching Slide 6
metrics plus prescriptions for all 6 locked clinical protocols.
"""

from __future__ import annotations

from collections.abc import AsyncGenerator
from datetime import datetime, timedelta, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)

from app.config import Settings, get_settings
from app.models import Base, ClinicianPrescription, Patient, SessionTelemetry


class DatabaseManager:
    """Manages the async SQLAlchemy engine and session factory."""

    def __init__(self, settings: Settings | None = None) -> None:
        self.settings = settings or get_settings()
        self.db_url, self.connect_args, self.db_mode = (
            self.settings.normalized_database_config()
        )
        engine_kwargs: dict = {
            "echo": False,
            "future": True,
            "pool_pre_ping": True,
        }
        if self.connect_args:
            engine_kwargs["connect_args"] = self.connect_args
        self.engine: AsyncEngine = create_async_engine(self.db_url, **engine_kwargs)
        self.session_factory: async_sessionmaker[AsyncSession] = async_sessionmaker(
            bind=self.engine,
            class_=AsyncSession,
            expire_on_commit=False,
        )

    async def init_and_seed(self) -> None:
        """Create schema tables if missing and seed demo patient on empty DB."""
        async with self.engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)

        async with self.session_factory() as session:
            await seed_demo_data(session)

    async def dispose(self) -> None:
        """Dispose database connections on app shutdown."""
        await self.engine.dispose()


_db_manager: DatabaseManager | None = None


def get_db_manager() -> DatabaseManager:
    """Return active database manager, initializing lazily if needed."""
    global _db_manager
    if _db_manager is None:
        _db_manager = DatabaseManager()
    return _db_manager


def configure_db_manager(settings: Settings) -> DatabaseManager:
    """Reconfigure database manager (used by tests for isolated SQLite DBs)."""
    global _db_manager
    _db_manager = DatabaseManager(settings=settings)
    return _db_manager


async def get_db() -> AsyncGenerator[AsyncSession, None]:
    """FastAPI dependency yielding an async SQLAlchemy session."""
    manager = get_db_manager()
    async with manager.session_factory() as session:
        yield session


async def seed_demo_data(session: AsyncSession) -> None:
    """Seed Ramesh Sharma (Post-ACL Week 4) matching Slide 6 metrics if absent.

    Exact seeded 7-day totals (6 active days out of 7; D4 scheduled rest day):
      - Adherence: 6/7 Days
      - Clean reps: 24 + 26 + 27 + 28 + 29 + 30 = 164
      - Compensated reps: 6 + 5 + 4 + 3 + 2 + 2 = 22  (total 186 -> 88.2% clean)
      - Peak Flexion: 88.4° (+12.1° vs Week 3 baseline 76.3°)
      - Valgus (PRIMARY_ALIGNMENT) faults: 5 + 4 + 3 + 2 + 2 + 1 = 17 / 186 = 9.1% (~9%, down from 28%)
      - L/R Asymmetry (latest): 3.2°
      - Pain VAS delta: 4 -> 2
    """
    existing = await session.scalar(
        select(Patient).where(Patient.patient_id == "pat_ramesh_01")
    )
    if existing is not None:
        if existing.display_name in {"Ramesh Sharma", "Sunita Sharma"}:
            existing.display_name = "User"
            await session.commit()
        return

    now = datetime.now(timezone.utc).replace(minute=15, second=0, microsecond=0)

    patient = Patient(
        patient_id="pat_ramesh_01",
        display_name="User",
        age=62,
        rehab_phase_label="Post-ACL Week 4",
        clinician_name="Dr. Meera Nair, PT",
        primary_protocol_id="standing_hip_abduction",
        preferred_language="hi",
        baseline_week_peak_rom_deg=76.3,
        baseline_week_valgus_rate_pct=28.0,
        created_at=now - timedelta(days=28),
    )
    session.add(patient)

    prescriptions = [
        ClinicianPrescription(
            patient_id="pat_ramesh_01",
            protocol_id="mini_box_squat",
            rehab_phase_label="Post-ACL Week 4",
            target_reps=12,
            target_sets=3,
            target_rom_min_deg=45.0,
            target_rom_max_deg=85.0,
            safe_rom_ceiling_deg=95.0,
            hold_duration_sec=1.5,
            clinician_note="Focus on smooth tempo; keep knee aligned over 2nd toe.",
            updated_at=now - timedelta(days=2),
        ),
        ClinicianPrescription(
            patient_id="pat_ramesh_01",
            protocol_id="terminal_knee_extension",
            rehab_phase_label="Post-ACL Week 4",
            target_reps=15,
            target_sets=3,
            target_rom_min_deg=170.0,
            target_rom_max_deg=180.0,
            safe_rom_ceiling_deg=183.0,
            hold_duration_sec=3.0,
            clinician_note="Smooth quad squeeze to full lockout; avoid snapping knee back.",
            updated_at=now - timedelta(days=2),
        ),
        ClinicianPrescription(
            patient_id="pat_ramesh_01",
            protocol_id="shoulder_abduction",
            rehab_phase_label="Upper Mobility Maintenance",
            target_reps=10,
            target_sets=3,
            target_rom_min_deg=75.0,
            target_rom_max_deg=120.0,
            safe_rom_ceiling_deg=130.0,
            hold_duration_sec=2.0,
            clinician_note="Keep shoulders relaxed down away from ears; thumb pointed up.",
            updated_at=now - timedelta(days=2),
        ),
        ClinicianPrescription(
            patient_id="pat_ramesh_01",
            protocol_id="glute_bridge",
            rehab_phase_label="Post-ACL Week 4",
            target_reps=12,
            target_sets=3,
            target_rom_min_deg=165.0,
            target_rom_max_deg=178.0,
            safe_rom_ceiling_deg=185.0,
            hold_duration_sec=3.0,
            clinician_note="Press evenly through heels; avoid arching lower back.",
            updated_at=now - timedelta(days=2),
        ),
        ClinicianPrescription(
            patient_id="pat_ramesh_01",
            protocol_id="standing_hip_abduction",
            rehab_phase_label="Post-ACL Week 4",
            target_reps=12,
            target_sets=2,
            target_rom_min_deg=25.0,
            target_rom_max_deg=40.0,
            safe_rom_ceiling_deg=48.0,
            hold_duration_sec=2.0,
            clinician_note="Light fingertip balance on chair; keep torso tall.",
            updated_at=now - timedelta(days=2),
        ),
        ClinicianPrescription(
            patient_id="pat_ramesh_01",
            protocol_id="single_leg_stance",
            rehab_phase_label="Post-ACL Week 4",
            target_reps=5,
            target_sets=2,
            target_rom_min_deg=0.0,
            target_rom_max_deg=8.0,
            safe_rom_ceiling_deg=18.0,
            hold_duration_sec=10.0,
            clinician_note="Stand near sturdy chair; step down immediately if sway rises.",
            updated_at=now - timedelta(days=2),
        ),
    ]
    session.add_all(prescriptions)

    # 6 completed sessions across the last 7 days (days_ago: 6, 5, 4, [3=rest], 2, 1, 0)
    seeded_sessions_spec = [
        {
            "session_id": "seed_ramesh_d1",
            "days_ago": 6,
            "duration_sec": 340,
            "clean_reps": 24,
            "compensated_reps": 6,
            "target_reps": 30,
            "peak_rom_deg": 77.8,
            "avg_hold_sec": 1.5,
            "lr_asymmetry_deg": 5.4,
            "pain_vas_before": 4,
            "pain_vas_after": 4,
            "valgus": 5,
            "postural": 1,
            "fast_drop": 0,
            "occlusion": 1,
        },
        {
            "session_id": "seed_ramesh_d2",
            "days_ago": 5,
            "duration_sec": 355,
            "clean_reps": 26,
            "compensated_reps": 5,
            "target_reps": 31,
            "peak_rom_deg": 80.2,
            "avg_hold_sec": 1.5,
            "lr_asymmetry_deg": 4.9,
            "pain_vas_before": 4,
            "pain_vas_after": 3,
            "valgus": 4,
            "postural": 1,
            "fast_drop": 0,
            "occlusion": 1,
        },
        {
            "session_id": "seed_ramesh_d3",
            "days_ago": 4,
            "duration_sec": 360,
            "clean_reps": 27,
            "compensated_reps": 4,
            "target_reps": 31,
            "peak_rom_deg": 82.6,
            "avg_hold_sec": 1.6,
            "lr_asymmetry_deg": 4.5,
            "pain_vas_before": 4,
            "pain_vas_after": 3,
            "valgus": 3,
            "postural": 1,
            "fast_drop": 0,
            "occlusion": 0,
        },
        # Day 4 (days_ago=3) intentionally omitted as scheduled mid-week rest day -> 6/7 Days
        {
            "session_id": "seed_ramesh_d5",
            "days_ago": 2,
            "duration_sec": 350,
            "clean_reps": 28,
            "compensated_reps": 3,
            "target_reps": 31,
            "peak_rom_deg": 84.9,
            "avg_hold_sec": 1.6,
            "lr_asymmetry_deg": 3.9,
            "pain_vas_before": 3,
            "pain_vas_after": 3,
            "valgus": 2,
            "postural": 1,
            "fast_drop": 0,
            "occlusion": 1,
        },
        {
            "session_id": "seed_ramesh_d6",
            "days_ago": 1,
            "duration_sec": 348,
            "clean_reps": 29,
            "compensated_reps": 2,
            "target_reps": 31,
            "peak_rom_deg": 86.7,
            "avg_hold_sec": 1.6,
            "lr_asymmetry_deg": 3.5,
            "pain_vas_before": 3,
            "pain_vas_after": 2,
            "valgus": 2,
            "postural": 0,
            "fast_drop": 0,
            "occlusion": 0,
        },
        {
            "session_id": "seed_ramesh_d7",
            "days_ago": 0,
            "duration_sec": 362,
            "clean_reps": 30,
            "compensated_reps": 2,
            "target_reps": 32,
            "peak_rom_deg": 88.4,
            "avg_hold_sec": 1.7,
            "lr_asymmetry_deg": 3.2,
            "pain_vas_before": 3,
            "pain_vas_after": 2,
            "valgus": 1,
            "postural": 1,
            "fast_drop": 0,
            "occlusion": 0,
        },
    ]

    for item in seeded_sessions_spec:
        session.add(
            SessionTelemetry(
                session_id=item["session_id"],
                patient_id="pat_ramesh_01",
                protocol_id="mini_box_squat",
                completed_at=now - timedelta(days=item["days_ago"], hours=2),
                duration_sec=item["duration_sec"],
                language_code="hi",
                imu_pitch_deg=17.4,
                imu_roll_deg=0.5,
                clean_reps=item["clean_reps"],
                compensated_reps=item["compensated_reps"],
                target_reps=item["target_reps"],
                peak_rom_deg=item["peak_rom_deg"],
                avg_hold_sec=item["avg_hold_sec"],
                lr_asymmetry_deg=item["lr_asymmetry_deg"],
                pain_vas_before=item["pain_vas_before"],
                pain_vas_after=item["pain_vas_after"],
                aborted=False,
                abort_reason=None,
                fault_pain_rom_limit=0,
                fault_primary_alignment=item["valgus"],
                fault_postural_compensation=item["postural"],
                fault_fast_drop=item["fast_drop"],
                occlusion_pause_count=item["occlusion"],
                offline_recorded=True,
            )
        )

    await session.commit()
