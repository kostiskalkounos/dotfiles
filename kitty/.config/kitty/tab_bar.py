# Tab bar for `tab_bar_style custom`: kitty's separator style, with the tabs
# centred and the active session's name pinned to the right edge.

# Needs `tab_bar_align start`: kitty centres by shifting the whole bar, which
# would drag the session name off the edge, so the centring is done here.

from kitty.fast_data_types import Screen, get_options, wcswidth
from kitty.tab_bar import (
    DrawData,
    ExtraData,
    TabBarData,
    as_rgb,
    draw_tab_with_separator,
)
from kitty.utils import color_as_int

SESSION_GAP = 4

_widths: dict[int, int] = {}
_name = ""
_reserved = 0
_fg = 0


def _draw_plain(draw_data: DrawData, screen: Screen, text: str) -> None:
    "Draw text on the bar background in the session colour, keeping the tab's cursor style."
    c = screen.cursor
    fg, bg, bold, italic = c.fg, c.bg, c.bold, c.italic
    c.fg, c.bg = _fg, as_rgb(color_as_int(draw_data.default_bg))
    c.bold = c.italic = False
    screen.draw(text)
    c.fg, c.bg, c.bold, c.italic = fg, bg, bold, italic


def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    max_tab_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    global _name, _reserved, _fg
    measuring = extra_data.for_layout and max_tab_length == max(1, screen.columns - 2)

    if measuring:
        if index == 1:
            _widths.clear()
            _name, _reserved = "", 0
            _fg = as_rgb(color_as_int(get_options().color5))
        if tab.is_active:
            _name = tab.active_session_name or tab.session_name
            _reserved = SESSION_GAP + wcswidth(_name) if _name else 0
    elif index == 1 and not extra_data.for_layout:
        tabs_w = sum(_widths.values())
        centred = (screen.columns - tabs_w) // 2
        pad = min(centred, screen.columns - _reserved - tabs_w) - screen.cursor.x
        if pad > 0:
            _draw_plain(draw_data, screen, " " * pad)

    reserved = _reserved if is_last else 0
    if reserved:
        max_tab_length = max(1, max_tab_length - reserved)

    start = screen.cursor.x
    end = draw_tab_with_separator(
        draw_data, screen, tab, start, max_tab_length, index, is_last, extra_data
    )
    if measuring:
        _widths[index] = screen.cursor.x - start

    if reserved:
        if extra_data.for_layout:
            _draw_plain(draw_data, screen, " " * reserved)
        else:
            pad = screen.columns - (reserved - SESSION_GAP) - screen.cursor.x
            if pad > 0:
                _draw_plain(draw_data, screen, " " * pad + _name)
    return end
