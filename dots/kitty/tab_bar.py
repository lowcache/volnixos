# ~/.config/kitty/tab_bar.py
# Vertical edges (tab_bar_edge left|right): binder-style index tabs, flush against
# the page, active tab protruding one cell further; status block at the sidebar foot.
# Top/bottom edges keep the pill layout.
import datetime
import glob
import os
import re
import socket
import time

from kitty.boss import get_boss
from kitty.child import cmdline_of_pid, cwd_of_process
from kitty.fast_data_types import Color, Screen, add_timer, get_options
from kitty.tab_bar import (
    DrawData,
    ExtraData,
    Formatter,
    TabBarData,
    as_rgb,
    draw_attributed_string,
)
from kitty.utils import color_as_int

HOME = os.path.expanduser("~")

# --- Colors ---
# Resolved from kitty's live options on every draw, so the bar follows whatever
# theme is loaded (noctalia or otherwise), including runtime reloads.

def _col(c) -> int:
    return as_rgb(color_as_int(c))

def _mix(a: Color, b: Color, t: float) -> Color:
    return Color(*(round(x + (y - x) * t) for x, y in ((a.red, b.red), (a.green, b.green), (a.blue, b.blue))))

# Below this contrast an inactive tab is invisible against the bar background.
MIN_TAB_CONTRAST = 1.35

def _inactive_bg(dd: DrawData) -> Color:
    bg = dd.inactive_bg
    if bg.contrast(dd.default_bg) >= MIN_TAB_CONTRAST:
        return bg
    t = 0.08
    while t < 0.4:
        bg = _mix(dd.default_bg, dd.inactive_fg, t)
        if bg.contrast(dd.default_bg) >= MIN_TAB_CONTRAST:
            break
        t += 0.02
    return bg

# --- Glyphs (Nerd Font) ---
CAP_LEFT = ""
CAP_RIGHT = ""
ICON_ARCH = " "
ICON_CLOCK = " "
ICON_CALENDAR = " "
ICON_BATTERY_CHARGING = ""
ICON_BATTERY_DISCHARGING = ""
ICON_BELL = " "
ICON_MAXIMIZED = " "

# Bevelled outer corners of a tall tab (kitty renders these natively).
BEVEL_TL = "◢"
BEVEL_BL = "◥"
BEVEL_TR = "◣"
BEVEL_BR = "◤"
TAB_ROWS = 4

MAX_TITLE_LEN = 25
# Redraw cadence for the live stats (the clock only exists on the top/bottom pill layout).
REFRESH_TIME = 3

def _truncate(title: str, width: int) -> str:
    if width <= 0:
        return ""
    return title if len(title) <= width else title[: width - 1] + "…"

def _get_battery_info():
    opts = get_options()
    bats = sorted(glob.glob("/sys/class/power_supply/BAT*"))
    try:
        with open(f"{bats[0]}/status") as f:
            status = f.read().strip()
        with open(f"{bats[0]}/capacity") as f:
            percent = int(f.read().strip())
    except (IndexError, OSError, ValueError):
        return 0, ""
    icon = ICON_BATTERY_CHARGING if status != "Discharging" else ICON_BATTERY_DISCHARGING
    color = opts.color1 if percent < 20 else opts.color3 if percent < 50 else opts.color2
    return _col(color), f"{icon} {percent}%"

def _status_rows():
    opts = get_options()
    now = datetime.datetime.now()
    bat_color, bat_str = _get_battery_info()
    rows = [(_col(opts.color4), f"{ICON_CALENDAR}{now:%d %b}"), (_col(opts.color15), f"{ICON_CLOCK}{now:%H:%M}")]
    if bat_str:
        rows.insert(0, (bat_color, bat_str))
    return rows

# --- Vertical: index tabs ---

# Show the script these run rather than the interpreter itself.
INTERPRETERS = {"node", "python", "python3", "bash", "sh", "deno", "bun", "ruby", "perl"}

def _program_name(cmdline: list) -> str:
    name = os.path.basename(cmdline[0]) if cmdline else ""
    # Nix wrappers: argv0 can be ".foo-wrapped".
    name = name.removeprefix(".").removesuffix("-wrapped")
    if name in INTERPRETERS:
        args = iter(cmdline[1:])
        for a in args:
            if a in ("-c", "-e", "--eval"):
                # Inline code; bash -e is errexit, not eval, so let it fall through.
                if not (name in ("bash", "sh") and a == "-e"):
                    return name
                continue
            if a == "-m":
                return next(args, name)
            if not a.startswith("-"):
                return os.path.splitext(os.path.basename(a))[0] or name
    return name

def _tab_labels(tab: TabBarData) -> tuple[str, str]:
    """(program, folder); a title set by hand (set_tab_title) replaces the program."""
    t = get_boss().tab_for_id(tab.tab_id)
    w = t.active_window if t else None
    name = wd = ""
    if w is not None:
        # The oldest foreground process is what the shell launched; kitty's default
        # (newest) picks up helpers like MCP servers or a lingering wl-copy.
        pid = w.child.get_pid_for_cwd(oldest=True)
        if pid is not None:
            try:
                name = _program_name(cmdline_of_pid(pid))
                wd = cwd_of_process(pid) or ""
            except Exception:
                pass
        wd = wd or w.child.current_cwd or ""
    head = (t.name if t else "") or name or tab.title
    sub = "~" if wd == HOME else os.path.basename(wd.rstrip("/")) if wd else ""
    return head, sub

def _draw_vertical(draw_data: DrawData, screen: Screen, tab: TabBarData, index: int, extra_data: ExtraData) -> int:
    rail = _col(draw_data.default_bg)
    if tab.is_active:
        tab_bg, tab_fg = draw_data.active_bg, draw_data.active_fg
    else:
        tab_bg, tab_fg = _inactive_bg(draw_data), draw_data.inactive_fg
    bg, fg = _col(tab_bg), _col(tab_fg)
    dim = _col(_mix(tab_fg, tab_bg, 0.45))
    on_left = draw_data.tab_bar_edge == "left"
    width = screen.columns
    # Inactive tabs are one cell shorter, so the active one sticks out from the stack.
    inset = 0 if tab.is_active else 1
    body = width - inset - 1
    # Rows per tab come from tab_title_max_lines, clamped by kitty near the bottom.
    height = TAB_ROWS if draw_data.max_tab_title_lines >= TAB_ROWS else 1

    icons = ""
    if tab.needs_attention:
        icons += ICON_BELL
    if tab.layout_name == "stack":
        icons += ICON_MAXIMIZED
    num = f"{index} "
    room = body - len(num) - 1
    head, sub = _tab_labels(tab)
    head = _truncate(head, room - len(icons))
    sub = _truncate(sub, room)

    row = screen.cursor.y

    def edge(glyph: str) -> None:
        screen.cursor.bg, screen.cursor.fg = rail, bg
        screen.draw(glyph)

    def gap() -> None:
        if inset:
            screen.cursor.bg = rail
            screen.draw(" " * inset)

    def fill(n: int) -> None:
        screen.cursor.bg = bg
        screen.draw(" " * n)

    def label() -> None:
        screen.cursor.bg = bg
        screen.cursor.fg = dim
        screen.draw(num)
        if icons:
            screen.cursor.fg = _col(get_options().color1) if tab.needs_attention else fg
            screen.draw(icons)
        screen.cursor.fg = fg
        screen.draw(head + " " * max(0, body - 1 - len(num) - len(icons) - len(head)))

    def sublabel() -> None:
        screen.cursor.bg, screen.cursor.fg = bg, dim
        screen.cursor.bold = False
        screen.draw(" " * len(num) + sub + " " * max(0, body - 1 - len(num) - len(sub)))

    def line(y: int, outer: str, content) -> None:
        # outer: glyph on the protruding edge; content draws the body cells.
        screen.cursor.x, screen.cursor.y = 0, y
        if on_left:
            gap()
            edge(outer) if outer else fill(1)
            content()
        else:
            content()
            edge(outer) if outer else fill(1)
            gap()

    if height == 1:
        line(row, CAP_LEFT if on_left else CAP_RIGHT, lambda: (fill(1), label()))
    else:
        top, bottom = (BEVEL_TL, BEVEL_BL) if on_left else (BEVEL_TR, BEVEL_BR)
        line(row, top, lambda: fill(body))
        line(row + 1, "", lambda: (fill(1), label()))
        line(row + 2, "", lambda: (fill(1), sublabel()))
        line(row + 3, bottom, lambda: fill(body))
    end_x, end_y = screen.cursor.x, screen.cursor.y

    if extra_data.next_tab is None and not getattr(extra_data, "for_layout", False):
        _draw_status_block(draw_data, screen, end_y)
        screen.cursor.x, screen.cursor.y = end_x, end_y
    # kitty clears the sidebar with the cursor's bg before redrawing; leave it on the rail.
    screen.cursor.bg = rail
    return end_x

# --- Vertical: system card at the sidebar foot ---
ICON_HOST = "\uf108 "
ICON_LOAD = "\uf4bc "
ICON_MEM = "\uf2db "
ICON_TEMP = "\uf2c9 "
ICON_UPTIME = "\uf253 "
ICON_GEN = "\uf313 "
ICON_ANON_READY = "\uf09c "
ICON_ANON_SEALED = "\uf023 "
ICON_REBOOT = "\uf021 "
# vol.anon-mode.readyStamp: written only when the L4 readiness check passes.
ANON_STAMP = "/run/anon-mode/ready"
STATS_TTL = 2.0
CPUS = os.cpu_count() or 1
_stats_cache: tuple = (0.0, [])
_cpu_temp_file = None

def _read(path: str) -> str:
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""

def _cpu_temp() -> int | None:
    global _cpu_temp_file
    if _cpu_temp_file is None:  # hwmon numbering is not stable across boots
        _cpu_temp_file = next(
            (h + "/temp1_input" for h in glob.glob("/sys/class/hwmon/hwmon*") if _read(h + "/name") == "k10temp"), ""
        )
    raw = _read(_cpu_temp_file) if _cpu_temp_file else ""
    return int(raw) // 1000 if raw.isdigit() else None

def _uptime() -> str:
    s = int(float((_read("/proc/uptime").split() or ["0"])[0]))
    d, h, m = s // 86400, s % 86400 // 3600, s % 3600 // 60
    return f"{d}d{h}h" if d else f"{h}h{m}m" if h else f"{m}m"

def _mem_used_pct() -> int | None:
    info = {k: v.split()[0] for k, _, v in (l.partition(":") for l in _read("/proc/meminfo").splitlines())}
    try:
        return 100 - 100 * int(info["MemAvailable"]) // int(info["MemTotal"])
    except (KeyError, ValueError, ZeroDivisionError):
        return None

def _needs_reboot() -> bool:
    # Same comparison as nixos-needsreboot.
    return any(
        os.path.realpath(f"/run/booted-system/{p}") != os.path.realpath(f"/run/current-system/{p}")
        for p in ("kernel", "kernel-modules", "initrd")
    )

def _system_rows() -> list:
    """[(icon, text, color or None)]; None renders dim."""
    global _stats_cache
    now = time.monotonic()
    if now - _stats_cache[0] < STATS_TTL:
        return _stats_cache[1]
    o = get_options()
    rows = [(ICON_HOST, socket.gethostname(), None)]
    load = float((_read("/proc/loadavg").split() or ["0"])[0])
    rows.append((ICON_LOAD, f"{load:.2f}", o.color1 if load > CPUS else o.color3 if load > CPUS / 2 else None))
    mem = _mem_used_pct()
    if mem is not None:
        rows.append((ICON_MEM, f"{mem}%", o.color1 if mem > 90 else o.color3 if mem > 75 else None))
    temp = _cpu_temp()
    if temp is not None:
        rows.append((ICON_TEMP, f"{temp}°C", o.color1 if temp > 90 else o.color3 if temp > 80 else None))
    rows.append((ICON_UPTIME, _uptime(), None))
    gen = re.search(r"system-(\d+)-link", os.readlink("/nix/var/nix/profiles/system")) if os.path.islink("/nix/var/nix/profiles/system") else None
    if gen:
        rows.append((ICON_GEN, f"gen {gen[1]}", None))
    if os.path.exists(ANON_STAMP):
        rows.append((ICON_ANON_READY, "anon", o.color2))
    else:
        rows.append((ICON_ANON_SEALED, "sealed", None))
    if _needs_reboot():
        rows.append((ICON_REBOOT, "reboot", o.color3))
    _stats_cache = (now, rows)
    return rows

def _draw_status_block(draw_data: DrawData, screen: Screen, last_tab_row: int) -> None:
    rows = _system_rows()
    first = screen.lines - len(rows) - 2
    if first <= last_tab_row + 1:
        return
    rail = _col(draw_data.default_bg)
    card_bg = _inactive_bg(draw_data)
    bg = _col(card_bg)
    dim = _col(_mix(draw_data.inactive_fg, card_bg, 0.35))
    on_left = draw_data.tab_bar_edge == "left"
    body = screen.columns - 2  # one cell of inset like inactive tabs, one for the bevel
    screen.cursor.bold = screen.cursor.italic = False

    def line(y: int, outer: str, icon: str = "", text: str = "", color=None) -> None:
        # Layout mirrors the tabs: [rail][bevel|fill][body] on the left edge, reversed on the right.
        fg = dim if color is None else _col(color)
        # kitty renders these icons two cells wide over their trailing space; pad one more.
        content = f" {icon} {_truncate(text, body - 4)}" if icon else ""
        edge = (rail, bg, outer) if outer else (bg, bg, " ")
        segs = [(bg, fg, content), (bg, bg, " " * (body - len(content)))]
        segs = [(rail, rail, " "), edge, *segs] if on_left else [*segs, edge, (rail, rail, " ")]
        screen.cursor.x, screen.cursor.y = 0, y
        for cbg, cfg, s in segs:
            screen.cursor.bg, screen.cursor.fg = cbg, cfg
            screen.draw(s)

    top, bottom = (BEVEL_TL, BEVEL_BL) if on_left else (BEVEL_TR, BEVEL_BR)
    line(first, top)
    for i, (icon, text, color) in enumerate(rows):
        line(first + 1 + i, "", icon, text, color)
    line(first + 1 + len(rows), bottom)

# --- Horizontal: pills (top/bottom edges) ---
LEFT_SEP = ""
RIGHT_SEP = ""

def _draw_icon(screen: Screen, index: int) -> int:
    if index != 1:
        return 0
    fg, bg = screen.cursor.fg, screen.cursor.bg
    screen.cursor.fg = _col(get_options().color4)
    screen.cursor.bg = 0
    screen.draw(f" {ICON_ARCH} ")
    screen.cursor.fg, screen.cursor.bg = fg, bg
    return screen.cursor.x

def _draw_right_status(screen: Screen) -> int:
    rows = _status_rows()
    status_str = "  ".join(t for _, t in rows)
    draw_attributed_string(Formatter.reset, screen)
    screen.cursor.x = max(screen.cursor.x, screen.columns - len(status_str) - 4)
    for color, text in rows:
        screen.cursor.fg = color
        screen.draw(f" {text} ")
    return screen.cursor.x

def _draw_pill(draw_data: DrawData, screen: Screen, tab: TabBarData) -> int:
    if tab.is_active:
        tab_bg, tab_fg = _col(draw_data.active_bg), _col(draw_data.active_fg)
    else:
        tab_bg, tab_fg = _col(_inactive_bg(draw_data)), _col(draw_data.inactive_fg)
    screen.cursor.bg, screen.cursor.fg = 0, tab_bg
    screen.draw(LEFT_SEP)
    screen.cursor.bg, screen.cursor.fg = tab_bg, tab_fg
    if tab.needs_attention:
        screen.cursor.fg = _col(get_options().color1)
        screen.draw(f" {ICON_BELL}")
        screen.cursor.fg = tab_fg
    if tab.layout_name == "stack":
        screen.draw(f" {ICON_MAXIMIZED}")
    title = tab.title
    if len(title) > MAX_TITLE_LEN:
        part_len = (MAX_TITLE_LEN - 3) // 2
        title = f"{title[:part_len]}…{title[-part_len:]}"
    screen.draw(f" {title} ")
    screen.cursor.bg, screen.cursor.fg = 0, tab_bg
    screen.draw(RIGHT_SEP)
    screen.draw(" ")
    return screen.cursor.x

# --- Entry point ---

def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_title_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    global timer_id
    if timer_id is None:
        timer_id = add_timer(_redraw_tab_bar, REFRESH_TIME, True)

    if draw_data.tab_bar_edge in ("left", "right"):
        return _draw_vertical(draw_data, screen, tab, index, extra_data)

    _draw_icon(screen, index)
    _draw_pill(draw_data, screen, tab)
    if is_last:
        _draw_right_status(screen)
    return screen.cursor.x

def _redraw_tab_bar(timer_id):
    tm = get_boss().active_tab_manager
    if tm is not None:
        tm.mark_tab_bar_dirty()

timer_id = None
