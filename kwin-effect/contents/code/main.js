/*global effect, effects, animate, animationTime, Effect, QEasingCurve */
"use strict";

var scatterEffect = {
    duration: animationTime(280),
    offscreenGap: 60,

    loadConfig: function () {
        scatterEffect.duration = animationTime(280);
    },

    edgeTarget: function (w) {
        var g = w.screen.geometry;
        var cx = w.x + w.width / 2;
        var cy = w.y + w.height / 2;
        var dL = cx - g.x;
        var dR = (g.x + g.width)  - cx;
        var dT = cy - g.y;
        var dB = (g.y + g.height) - cy;
        var m = Math.min(dL, dR, dT, dB);
        var gap = scatterEffect.offscreenGap;
        if (m === dL) return { value1: g.x - w.width - gap,            value2: w.y };
        if (m === dR) return { value1: g.x + g.width + gap,            value2: w.y };
        if (m === dT) return { value1: w.x,                            value2: g.y - w.height - gap };
        return                { value1: w.x,                            value2: g.y + g.height + gap };
    },

    scatter: function (showing) {
        var stack = effects.stackingOrder;
        for (var i = 0; i < stack.length; ++i) {
            var w = stack[i];
            if (!w.visible || !(showing || w.scatteredByShowDeskAnimation)) {
                continue;
            }
            if (w.desktopWindow || w.dock) {
                continue;
            }
            w.scatteredByShowDeskAnimation = showing;
            var dest = scatterEffect.edgeTarget(w);
            if (showing) {
                animate({
                    window: w,
                    animations: [{
                        type: Effect.Position,
                        curve: QEasingCurve.InCubic,
                        duration: scatterEffect.duration,
                        to: dest
                    }, {
                        type: Effect.Opacity,
                        curve: QEasingCurve.InCubic,
                        duration: scatterEffect.duration,
                        to: 0.0
                    }]
                });
            } else {
                animate({
                    window: w,
                    duration: scatterEffect.duration,
                    animations: [{
                        type: Effect.Position,
                        curve: QEasingCurve.OutCubic,
                        from: dest
                    }, {
                        type: Effect.Opacity,
                        curve: QEasingCurve.OutCubic,
                        from: 0.0
                    }]
                });
            }
        }
    },

    init: function () {
        scatterEffect.loadConfig();
        effects.showingDesktopChanged.connect(scatterEffect.scatter);
    }
};

scatterEffect.init();
