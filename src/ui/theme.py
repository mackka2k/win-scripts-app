"""Theme configuration for CustomTkinter UI."""

from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class Colors:
    """Application color palette (clean light theme)."""

    bg_primary: str = "#f8fafc"
    bg_secondary: str = "#ffffff"
    bg_tertiary: str = "#eef2f7"
    bg_hover: str = "#e6edf5"
    bg_selected: str = "#dbeafe"

    text_primary: str = "#0f172a"
    text_secondary: str = "#334155"
    text_tertiary: str = "#64748b"

    accent: str = "#2563eb"
    accent_hover: str = "#1d4ed8"
    accent_subtle: str = "#eff6ff"

    success: str = "#15803d"
    warning: str = "#b45309"
    error: str = "#dc2626"
    error_hover: str = "#b91c1c"
    info: str = "#2563eb"

    border: str = "#d7e0ea"
    border_strong: str = "#bfd0e3"


@dataclass(frozen=True)
class Fonts:
    """Font configuration."""

    family: str = "Segoe UI"
    family_mono: str = "Consolas"

    size_small: int = 11
    size_normal: int = 13
    size_large: int = 15
    size_title: int = 22


class Theme:
    """Static theme provider."""

    colors = Colors()
    fonts = Fonts()
