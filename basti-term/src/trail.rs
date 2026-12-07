//! Micro-animation de TP du curseur façon Kitty (physique par coin + gradient doux, 0 % CPU au repos).

use gtk4::cairo;
use gtk4::glib;
use gtk4::prelude::*;
use gtk4::DrawingArea;
use std::cell::RefCell;
use std::rc::Rc;
use std::time::Instant;
use vte4::prelude::*;

use crate::config::ConfigStore;
use crate::theme::ThemeManager;

#[derive(Clone, Copy, Debug)]
struct Rect {
    x: f64,
    y: f64,
    w: f64,
    h: f64,
}

impl Rect {
    fn corners(self) -> [(f64, f64); 4] {
        [
            (self.x, self.y),
            (self.x + self.w, self.y),
            (self.x + self.w, self.y + self.h),
            (self.x, self.y + self.h),
        ]
    }

    fn center(self) -> (f64, f64) {
        (self.x + self.w * 0.5, self.y + self.h * 0.5)
    }
}

/// Enveloppe convexe (Andrew's monotone chain) : garantit zéro auto-intersection en toute direction.
pub fn convex_hull(mut pts: Vec<(f64, f64)>) -> Vec<(f64, f64)> {
    pts.sort_by(|a, b| {
        a.0.partial_cmp(&b.0)
            .unwrap_or(std::cmp::Ordering::Equal)
            .then_with(|| a.1.partial_cmp(&b.1).unwrap_or(std::cmp::Ordering::Equal))
    });
    pts.dedup_by(|a, b| (a.0 - b.0).abs() < 1e-4 && (a.1 - b.1).abs() < 1e-4);
    if pts.len() <= 2 {
        return pts;
    }
    let cross = |o: (f64, f64), a: (f64, f64), b: (f64, f64)| -> f64 {
        (a.0 - o.0) * (b.1 - o.1) - (a.1 - o.1) * (b.0 - o.0)
    };
    let mut lower: Vec<(f64, f64)> = Vec::with_capacity(pts.len());
    for &p in &pts {
        while lower.len() >= 2 && cross(lower[lower.len() - 2], lower[lower.len() - 1], p) <= 0.0 {
            lower.pop();
        }
        lower.push(p);
    }
    let mut upper: Vec<(f64, f64)> = Vec::with_capacity(pts.len());
    for &p in pts.iter().rev() {
        while upper.len() >= 2 && cross(upper[upper.len() - 2], upper[upper.len() - 1], p) <= 0.0 {
            upper.pop();
        }
        upper.push(p);
    }
    lower.pop();
    upper.pop();
    lower.extend(upper);
    lower
}

struct TrailState {
    prev_cell: Option<(i64, i64)>,
    prev_top_row: f64,
    last_move_at: Option<Instant>,
    // 4 coins animés individuellement (exact modèle Kitty/Neovide)
    corners: [(f64, f64); 4],
    target: [(f64, f64); 4],
    tail_center: (f64, f64),
    head_center: (f64, f64),
    active: bool,
    last_time_us: i64,
    tick_running: bool,
}

impl Default for TrailState {
    fn default() -> Self {
        Self {
            prev_cell: None,
            prev_top_row: 0.0,
            last_move_at: None,
            corners: [(0.0, 0.0); 4],
            target: [(0.0, 0.0); 4],
            tail_center: (0.0, 0.0),
            head_center: (0.0, 0.0),
            active: false,
            last_time_us: 0,
            tick_running: false,
        }
    }
}

pub fn create_cursor_trail(
    vte: &vte4::Terminal,
    config: ConfigStore,
    theme: ThemeManager,
) -> DrawingArea {
    let area = DrawingArea::new();
    area.set_can_target(false);
    area.set_can_focus(false);
    area.set_hexpand(true);
    area.set_vexpand(true);

    let state = Rc::new(RefCell::new(TrailState::default()));

    // Dégradé linéaire soyeux qui fond la queue dans le vide et se raccorde naturellement au curseur
    let st_draw = state.clone();
    let th_draw = theme.clone();
    area.set_draw_func(move |_a, cr, _w, _h| {
        let st = st_draw.borrow();
        if !st.active {
            return;
        }
        let (tx, ty) = st.tail_center;
        let (hx, hy) = st.head_center;
        let dist = (hx - tx).hypot(hy - ty);
        if dist < 1.0 {
            return;
        }

        let mut pts = Vec::with_capacity(8);
        pts.extend_from_slice(&st.corners);
        pts.extend_from_slice(&st.target);
        let hull = convex_hull(pts);
        if hull.len() < 3 {
            return;
        }

        let (r, g, b) = th_draw.accent_rgb();
        // Fondu naturel quand la queue rejoint le curseur
        let strength = (dist / 24.0).clamp(0.0, 1.0);
        let head_alpha = 0.72 * strength;

        let grad = cairo::LinearGradient::new(tx, ty, hx, hy);
        grad.add_color_stop_rgba(0.0, r, g, b, 0.0);
        grad.add_color_stop_rgba(0.35, r, g, b, head_alpha * 0.28);
        grad.add_color_stop_rgba(0.75, r, g, b, head_alpha * 0.72);
        grad.add_color_stop_rgba(1.0, r, g, b, head_alpha);

        cr.new_path();
        cr.move_to(hull[0].0, hull[0].1);
        for &(x, y) in &hull[1..] {
            cr.line_to(x, y);
        }
        cr.close_path();
        let _ = cr.set_source(&grad);
        let _ = cr.fill();
    });

    let vte_weak = vte.downgrade();
    let area_weak = area.downgrade();
    let st_move = state.clone();
    let cfg_move = config.clone();

    vte.connect_cursor_moved(move |_| {
        let (Some(vte), Some(area)) = (vte_weak.upgrade(), area_weak.upgrade()) else {
            return;
        };
        let cfg = cfg_move.snapshot();
        if !cfg.curseur_trail {
            let mut st = st_move.borrow_mut();
            if st.active {
                st.active = false;
                area.queue_draw();
            }
            return;
        }

        let (col, row) = vte.cursor_position();
        let top_row = vte.vadjustment().map(|a| a.value()).unwrap_or(0.0);
        let Some(target_rect) = cursor_rect(&vte, &cfg.curseur_forme, col, row, top_row) else {
            return;
        };

        let now = Instant::now();
        let mut start_tick = false;
        {
            let mut st = st_move.borrow_mut();

            // Si le viewport a défilé (scroll historique / flux massif), on recale sans tirer de traînée parasite
            if (top_row - st.prev_top_row).abs() > 0.5 {
                st.prev_top_row = top_row;
                st.prev_cell = Some((col, row));
                st.corners = target_rect.corners();
                st.target = target_rect.corners();
                st.last_move_at = Some(now);
                if st.active {
                    st.active = false;
                    area.queue_draw();
                }
                return;
            }
            st.prev_top_row = top_row;

            let Some((pcol, prow)) = st.prev_cell else {
                st.prev_cell = Some((col, row));
                st.corners = target_rect.corners();
                st.target = target_rect.corners();
                st.last_move_at = Some(now);
                return;
            };

            let dwell_ms = st
                .last_move_at
                .map(|t| now.duration_since(t).as_millis())
                .unwrap_or(100);
            st.last_move_at = Some(now);

            let delta_cells = (col - pcol).abs() + (row - prow).abs();
            st.prev_cell = Some((col, row));

            // Filtre les flux rapides (< 3 ms entre déplacements) et les micro-pas d'1 caractère
            if !st.active && (delta_cells < cfg.curseur_trail_seuil as i64 || dwell_ms < 3) {
                st.corners = target_rect.corners();
                st.target = target_rect.corners();
                return;
            }

            if !st.active {
                let start =
                    cursor_rect(&vte, &cfg.curseur_forme, pcol, prow, top_row).unwrap_or(target_rect);
                st.corners = start.corners();
                st.tail_center = start.center();
            }

            st.target = target_rect.corners();
            st.head_center = target_rect.center();
            st.active = true;

            if !st.tick_running {
                st.tick_running = true;
                st.last_time_us = 0;
                start_tick = true;
            }
        }

        if start_tick {
            let st_tick = st_move.clone();
            let cfg_tick = cfg_move.clone();
            area.add_tick_callback(move |a, clock| {
                let mut st = st_tick.borrow_mut();
                if !st.active {
                    st.tick_running = false;
                    return glib::ControlFlow::Break;
                }

                let now_us = clock.frame_time();
                let dt = if st.last_time_us == 0 {
                    0.016
                } else {
                    ((now_us - st.last_time_us) as f64 / 1_000_000.0).clamp(0.001, 0.04)
                };
                st.last_time_us = now_us;

                // Physique par coin (modèle Kitty) : les coins les plus proches arrivent vite,
                // les coins arrière suivent plus souplement selon le produit scalaire
                let mut dists = [0.0f64; 4];
                let mut max_d = 0.0f64;
                let mut min_d = f64::INFINITY;
                for i in 0..4 {
                    let d = (st.target[i].0 - st.corners[i].0)
                        .hypot(st.target[i].1 - st.corners[i].1);
                    dists[i] = d;
                    max_d = max_d.max(d);
                    min_d = min_d.min(d);
                }

                if max_d < 0.55 {
                    st.corners = st.target;
                    st.active = false;
                    st.tick_running = false;
                    a.queue_draw();
                    return glib::ControlFlow::Break;
                }

                let slow_tau = cfg_tick.snapshot().curseur_trail_duree.clamp(0.06, 0.45);
                let fast_tau = (slow_tau * 0.22).max(0.025);
                let span = (max_d - min_d).max(1e-4);

                let mut sx = 0.0;
                let mut sy = 0.0;
                for i in 0..4 {
                    // Les coins proches (avant) prennent fast_tau, les coins éloignés (queue) prennent slow_tau
                    let weight = ((dists[i] - min_d) / span).powf(0.8);
                    let tau = fast_tau + weight * (slow_tau - fast_tau);
                    let alpha = 1.0 - (-dt / tau).exp();
                    st.corners[i].0 += (st.target[i].0 - st.corners[i].0) * alpha;
                    st.corners[i].1 += (st.target[i].1 - st.corners[i].1) * alpha;
                    sx += st.corners[i].0;
                    sy += st.corners[i].1;
                }
                st.tail_center = (sx * 0.25, sy * 0.25);

                a.queue_draw();
                glib::ControlFlow::Continue
            });
        }
    });

    area
}

fn cursor_rect(vte: &vte4::Terminal, forme: &str, col: i64, row: i64, top_row: f64) -> Option<Rect> {
    let cw = vte.char_width() as f64;
    let ch = vte.char_height() as f64;
    if cw <= 0.0 || ch <= 0.0 {
        return None;
    }
    let x = col as f64 * cw;
    let y = (row as f64 - top_row) * ch;
    let (w, h, dy) = match forme {
        "block" => (cw, ch, 0.0),
        "underline" => {
            let uh = (ch * 0.14).max(2.0);
            (cw, uh, ch - uh)
        }
        _ => ((cw * 0.22).max(2.0), ch, 0.0),
    };
    Some(Rect {
        x,
        y: y + dy,
        w,
        h,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_convex_hull_sans_croisement() {
        let a = Rect { x: 0.0, y: 0.0, w: 2.0, h: 18.0 };
        let b = Rect { x: 120.0, y: 54.0, w: 2.0, h: 18.0 };
        let mut pts = Vec::new();
        pts.extend_from_slice(&a.corners());
        pts.extend_from_slice(&b.corners());
        let hull = convex_hull(pts);
        assert!(hull.len() >= 4 && hull.len() <= 6);
        let n = hull.len();
        for i in 0..n {
            let o = hull[i];
            let p1 = hull[(i + 1) % n];
            let p2 = hull[(i + 2) % n];
            let cross = (p1.0 - o.0) * (p2.1 - o.1) - (p1.1 - o.1) * (p2.0 - o.0);
            assert!(cross >= -1e-6);
        }
    }
}
