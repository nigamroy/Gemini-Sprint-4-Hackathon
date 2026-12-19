"""Self-contained <=12 KB Warm Clinical Atelier SVG WhatsApp Doctor Card generator.

Renders Slide 6 clinical progress metrics (adherence, clean vs compensated reps,
Peak ROM + delta, Valgus rate trend, L/R asymmetry, Pain VAS delta, 7-day SVG
ROM polyline with clinician Safe ROM Ceiling reference, and structured clinical
summary note) with zero patient imagery and strict <= 12,288-byte budget.
"""

from __future__ import annotations

import textwrap
from xml.sax.saxutils import escape

from app.config import MAX_DOCTOR_CARD_SVG_BYTES
from app.protocols_data import SAFETY_DISCLAIMER_FULL
from app.schemas import PatientProgressResponse
from app.services.summary_ai import build_deterministic_clinician_note


def _safe_text(value: str) -> str:
    return escape(value, {'"': "&quot;", "'": "&apos;"})


def _wrap_note_lines(note: str, width: int = 86, max_lines: int = 2) -> list[str]:
    lines = textwrap.wrap(note.strip(), width=width)
    if len(lines) > max_lines:
        trimmed = lines[:max_lines]
        trimmed[-1] = trimmed[-1][: max(0, width - 3)].rstrip() + "..."
        return trimmed
    return lines or [""]


def render_doctor_card_svg(progress: PatientProgressResponse) -> str:
    """Render a crisp, Warm Clinical Atelier SVG WhatsApp Doctor Card (<= 12 KB)."""
    # Find active primary protocol Safe ROM Ceiling
    ceiling_deg = 95.0
    for pres in progress.prescriptions:
        if pres.protocol_id == progress.primary_protocol_id:
            ceiling_deg = pres.safe_rom_ceiling_deg
            break

    patient_title = _safe_text(
        f"{progress.display_name}, {progress.age}y · {progress.rehab_phase_label}"
    )
    clinician_line = _safe_text(f"Clinician: {progress.clinician_name}")

    delta_sign = "+" if progress.peak_rom_delta_deg >= 0 else ""
    delta_label = f"{delta_sign}{progress.peak_rom_delta_deg:.1f}° vs Wk 3"
    valgus_int = round(progress.valgus_rate_pct)
    prev_valgus_int = round(progress.valgus_rate_previous_pct)
    valgus_color = "#11644D" if valgus_int <= 15 else "#C84B24"
    valgus_sub = f"down from {prev_valgus_int}%" if valgus_int <= prev_valgus_int else f"from {prev_valgus_int}%"

    clean_pct = round(progress.clean_rep_rate_pct)
    comp_pct = max(0, 100 - clean_pct)
    bar_total_w = 188.0
    clean_bar_w = round((clean_pct / 100.0) * bar_total_w, 1)
    comp_bar_w = round(bar_total_w - clean_bar_w, 1)

    # 7-day trend chart geometry (left panel: x=36..364, y=198..296)
    chart_left = 48.0
    chart_right = 356.0
    chart_top = 200.0
    chart_bottom = 290.0
    chart_w = chart_right - chart_left
    chart_h = chart_bottom - chart_top

    active_roms = [pt.peak_rom_deg for pt in progress.trend_7d if pt.peak_rom_deg is not None]
    min_rom = min(active_roms + [progress.peak_rom_baseline_deg, 65.0]) - 5.0
    max_rom = max(active_roms + [ceiling_deg, 95.0]) + 4.0
    rom_span = max(max_rom - min_rom, 10.0)

    def y_for_rom(deg: float) -> float:
        ratio = (deg - min_rom) / rom_span
        return round(chart_bottom - (ratio * chart_h), 1)

    ceiling_y = y_for_rom(ceiling_deg)

    points_coords: list[tuple[float, float, str, bool, float | None]] = []
    n_days = max(len(progress.trend_7d), 1)
    step_x = chart_w / max(n_days - 1, 1)
    for idx, pt in enumerate(progress.trend_7d):
        x = round(chart_left + idx * step_x, 1)
        if pt.peak_rom_deg is not None:
            y = y_for_rom(pt.peak_rom_deg)
            points_coords.append((x, y, pt.day_label, True, pt.peak_rom_deg))
        else:
            points_coords.append((x, chart_bottom, pt.day_label, False, None))

    active_pts = [(x, y) for x, y, _, ok, _ in points_coords if ok]
    polyline_str = " ".join(f"{x},{y}" for x, y in active_pts)

    area_polygon = ""
    if len(active_pts) >= 2:
        first_x = active_pts[0][0]
        last_x = active_pts[-1][0]
        area_pts = f"{first_x},{chart_bottom} {polyline_str} {last_x},{chart_bottom}"
        area_polygon = f'<polygon points="{area_pts}" fill="#E8F3EE" opacity="0.85"/>'

    dots_and_labels: list[str] = []
    for x, y, day_label, ok, rom_val in points_coords:
        dots_and_labels.append(
            f'<text x="{x}" y="308" text-anchor="middle" font-size="10" fill="#5E5B54" class="m">{_safe_text(day_label)}</text>'
        )
        if ok and rom_val is not None:
            dots_and_labels.append(
                f'<circle cx="{x}" cy="{y}" r="4" fill="#11644D" stroke="#FAF9F5" stroke-width="1.5"/>'
            )
            if day_label in {"D1", "D7"}:
                dots_and_labels.append(
                    f'<text x="{x}" y="{round(y - 8, 1)}" text-anchor="middle" font-size="9.5" font-weight="600" fill="#11644D" class="m">{rom_val:.1f}°</text>'
                )
        else:
            dots_and_labels.append(
                f'<text x="{x}" y="286" text-anchor="middle" font-size="8.5" fill="#5E5B54" class="s">rest</text>'
            )

    note_text = build_deterministic_clinician_note(progress)
    note_lines = _wrap_note_lines(note_text, width=88, max_lines=2)
    note_line_1 = _safe_text(note_lines[0])
    note_line_2 = _safe_text(note_lines[1]) if len(note_lines) > 1 else ""

    fb = progress.fault_breakdown
    disclaimer = _safe_text(SAFETY_DISCLAIMER_FULL)

    svg = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="640" height="440" viewBox="0 0 640 440" role="img" aria-label="PhysioMirror Clinical Progress Card">'
        "<style>"
        ".s{font-family:'Plus Jakarta Sans',-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif}"
        ".m{font-family:'IBM Plex Mono',ui-monospace,SFMono-Regular,Menlo,monospace}"
        "</style>"
        '<rect width="640" height="440" rx="18" fill="#FAF9F5" stroke="#E5E0D5" stroke-width="1.5"/>'
        # Header band
        '<rect x="20" y="18" width="10" height="36" rx="5" fill="#11644D"/>'
        '<text x="38" y="34" font-size="16" font-weight="700" fill="#181817" class="s">PhysioMirror · Clinical Progress Card</text>'
        f'<text x="38" y="51" font-size="12" fill="#5E5B54" class="s">{patient_title} · {clinician_line}</text>'
        '<rect x="466" y="21" width="154" height="24" rx="12" fill="#E8F3EE" stroke="#11644D" stroke-opacity="0.25"/>'
        '<text x="543" y="37" text-anchor="middle" font-size="10" font-weight="600" fill="#11644D" class="m">ZERO-VIDEO · ≤12 KB</text>'
        '<line x1="20" y1="66" x2="620" y2="66" stroke="#E5E0D5"/>'
        # 4 KPI Cards
        # KPI 1: Adherence
        '<rect x="20" y="78" width="142" height="72" rx="12" fill="#FFFFFF" stroke="#E5E0D5"/>'
        '<text x="32" y="96" font-size="10.5" font-weight="600" fill="#5E5B54" class="s">Adherence</text>'
        f'<text x="32" y="123" font-size="22" font-weight="700" fill="#181817" class="m">{_safe_text(progress.adherence_label)}</text>'
        f'<text x="32" y="140" font-size="10.5" fill="#11644D" class="m">{progress.clean_reps} clean / {progress.compensated_reps} comp</text>'
        # KPI 2: Peak ROM
        '<rect x="172" y="78" width="142" height="72" rx="12" fill="#FFFFFF" stroke="#E5E0D5"/>'
        '<text x="184" y="96" font-size="10.5" font-weight="600" fill="#5E5B54" class="s">Peak Flexion ROM</text>'
        f'<text x="184" y="123" font-size="22" font-weight="700" fill="#11644D" class="m">{progress.peak_rom_deg:.1f}°</text>'
        f'<text x="184" y="140" font-size="10.5" fill="#11644D" class="m">{_safe_text(delta_label)}</text>'
        # KPI 3: Valgus Rate
        '<rect x="324" y="78" width="142" height="72" rx="12" fill="#FFFFFF" stroke="#E5E0D5"/>'
        '<text x="336" y="96" font-size="10.5" font-weight="600" fill="#5E5B54" class="s">Valgus Fault Rate</text>'
        f'<text x="336" y="123" font-size="22" font-weight="700" fill="{valgus_color}" class="m">{valgus_int}%</text>'
        f'<text x="336" y="140" font-size="10.5" fill="#5E5B54" class="s">{_safe_text(valgus_sub)}</text>'
        # KPI 4: Pain VAS & Symmetry
        '<rect x="476" y="78" width="144" height="72" rx="12" fill="#FFFFFF" stroke="#E5E0D5"/>'
        '<text x="488" y="96" font-size="10.5" font-weight="600" fill="#5E5B54" class="s">Pain VAS &amp; Sym</text>'
        f'<text x="488" y="123" font-size="22" font-weight="700" fill="#181817" class="m">{progress.pain_vas_start}→{progress.pain_vas_current}/10</text>'
        f'<text x="488" y="140" font-size="10.5" fill="#5E5B54" class="m">L/R Asym {progress.lr_asymmetry_deg:.1f}°</text>'
        # Middle Left: 7-Day Peak ROM Trend Card
        '<rect x="20" y="162" width="366" height="158" rx="12" fill="#FFFFFF" stroke="#E5E0D5"/>'
        '<text x="34" y="182" font-size="12" font-weight="600" fill="#181817" class="s">7-Day Peak ROM Trend</text>'
        f'<text x="372" y="182" text-anchor="end" font-size="10" fill="#C84B24" class="m">Safe Ceiling {ceiling_deg:.0f}°</text>'
        f'<line x1="{chart_left}" y1="{chart_bottom}" x2="{chart_right}" y2="{chart_bottom}" stroke="#E5E0D5"/>'
        f'<line x1="{chart_left}" y1="{round((chart_top + chart_bottom) / 2, 1)}" x2="{chart_right}" y2="{round((chart_top + chart_bottom) / 2, 1)}" stroke="#F2EFE7"/>'
        f'<line x1="{chart_left}" y1="{ceiling_y}" x2="{chart_right}" y2="{ceiling_y}" stroke="#C84B24" stroke-dasharray="4 3" stroke-width="1.2"/>'
        f"{area_polygon}"
        f'<polyline fill="none" stroke="#11644D" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" points="{polyline_str}"/>'
        f'{"".join(dots_and_labels)}'
        # Middle Right: Rep Quality & Fault Mix
        '<rect x="398" y="162" width="222" height="158" rx="12" fill="#FFFFFF" stroke="#E5E0D5"/>'
        '<text x="412" y="182" font-size="12" font-weight="600" fill="#181817" class="s">Rep Quality &amp; Guard Mix</text>'
        f'<text x="412" y="203" font-size="11" font-weight="600" fill="#11644D" class="m">{clean_pct}% Clean</text>'
        f'<text x="604" y="203" text-anchor="end" font-size="11" fill="#C84B24" class="m">{comp_pct}% Comp</text>'
        f'<rect x="412" y="211" width="{clean_bar_w}" height="12" rx="4" fill="#11644D"/>'
        f'<rect x="{round(412 + clean_bar_w, 1)}" y="211" width="{comp_bar_w}" height="12" rx="4" fill="#C84B24"/>'
        f'<text x="412" y="246" font-size="11" fill="#5E5B54" class="s">1. Safe ROM Guard</text>'
        f'<text x="604" y="246" text-anchor="end" font-size="11" font-weight="600" fill="#181817" class="m">{fb.PAIN_ROM_LIMIT}</text>'
        f'<text x="412" y="266" font-size="11" fill="#5E5B54" class="s">2. Alignment / Valgus</text>'
        f'<text x="604" y="266" text-anchor="end" font-size="11" font-weight="600" fill="#C84B24" class="m">{fb.PRIMARY_ALIGNMENT}</text>'
        f'<text x="412" y="286" font-size="11" fill="#5E5B54" class="s">3. Posture / Lean</text>'
        f'<text x="604" y="286" text-anchor="end" font-size="11" font-weight="600" fill="#181817" class="m">{fb.POSTURAL_COMPENSATION}</text>'
        f'<text x="412" y="306" font-size="11" fill="#5E5B54" class="s">4. Tempo / Fast Drop</text>'
        f'<text x="604" y="306" text-anchor="end" font-size="11" font-weight="600" fill="#181817" class="m">{fb.FAST_DROP}</text>'
        # Bottom Clinical Note Surface
        '<rect x="20" y="332" width="600" height="66" rx="12" fill="#F2EFE7" stroke="#E5E0D5"/>'
        '<text x="34" y="351" font-size="11" font-weight="700" fill="#11644D" class="s">Structured Clinical Handoff Note</text>'
        f'<text x="34" y="369" font-size="11.5" fill="#181817" class="s">{note_line_1}</text>'
        f'<text x="34" y="386" font-size="11.5" fill="#181817" class="s">{note_line_2}</text>'
        # Footer Disclaimer
        f'<text x="320" y="421" text-anchor="middle" font-size="9.2" fill="#5E5B54" class="s">{disclaimer}</text>'
        "</svg>"
    )

    encoded = svg.encode("utf-8")
    if len(encoded) > MAX_DOCTOR_CARD_SVG_BYTES:  # pragma: no cover - defensive size guard
        raise ValueError(
            f"Generated Doctor Card SVG ({len(encoded)} bytes) exceeds "
            f"{MAX_DOCTOR_CARD_SVG_BYTES}-byte budget."
        )
    return svg
