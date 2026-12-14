import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:lepanio/battery/battery_stream_state.dart';
import 'package:lepanio/models/battery_info.dart';

class AnimatedBatteryView extends StatefulWidget {
  const AnimatedBatteryView({super.key, required this.state});

  final BatteryStreamState state;

  @override
  State<AnimatedBatteryView> createState() => _AnimatedBatteryViewState();
}

class _AnimatedBatteryViewState extends State<AnimatedBatteryView>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _shimmer;
  late final AnimationController _orbit;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _shimmer.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.state.snapshot;
    if (info == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final charging = info.isCharging;
    final glow = charging
        ? Color.lerp(
            const Color(0xFF39FF14),
            const Color(0xFF00E5FF),
            _pulse.value,
          )!
        : const Color(0xFF66BB6A);

    return Stack(
      fit: StackFit.expand,
      children: [
        _AmbientGlow(
          orbit: _orbit,
          shimmer: _shimmer,
          accent: glow,
          charging: charging,
        ),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              AnimatedBuilder(
              animation: Listenable.merge([_pulse, _shimmer]),
              builder: (context, _) {
                return _GlowingGlassCard(
                  glowColor: glow,
                  pulse: _pulse.value,
                  child: _BatteryContent(
                    info: info,
                    historyMa: widget.state.currentHistoryMa,
                    glowColor: glow,
                    pulse: _pulse.value,
                  ),
                );
              },
              ),
              if (widget.state.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  widget.state.error!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({
    required this.orbit,
    required this.shimmer,
    required this.accent,
    required this.charging,
  });

  final Animation<double> orbit;
  final Animation<double> shimmer;
  final Color accent;
  final bool charging;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([orbit, shimmer]),
      builder: (context, _) {
        final t = orbit.value * 2 * math.pi;
        final s = shimmer.value;
        return CustomPaint(
          painter: _AmbientGlowPainter(
            accent: accent,
            charging: charging,
            orbitX: math.cos(t),
            orbitY: math.sin(t),
            shimmer: s,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _AmbientGlowPainter extends CustomPainter {
  _AmbientGlowPainter({
    required this.accent,
    required this.charging,
    required this.orbitX,
    required this.orbitY,
    required this.shimmer,
  });

  final Color accent;
  final bool charging;
  final double orbitX;
  final double orbitY;
  final double shimmer;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF0A0F0A),
          Color.lerp(const Color(0xFF101810), accent, 0.12)!,
          const Color(0xFF050608),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, base);

    if (!charging) return;

    void blob(double x, double y, double r, Color c, double alpha) {
      final paint = Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80)
        ..color = c.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, paint);
    }

    final cx = size.width * (0.5 + orbitX * 0.35);
    final cy = size.height * (0.25 + orbitY * 0.15);
    blob(cx, cy, 120, accent, 0.22 + shimmer * 0.12);
    blob(
      size.width * (0.2 - orbitX * 0.1),
      size.height * 0.7,
      90,
      const Color(0xFF00E5FF),
      0.08 + (1 - shimmer) * 0.08,
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter oldDelegate) => true;
}

class _GlowingGlassCard extends StatelessWidget {
  const _GlowingGlassCard({
    required this.glowColor,
    required this.pulse,
    required this.child,
  });

  final Color glowColor;
  final double pulse;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final spread = 6 + pulse * 14;
    final alpha = 0.35 + pulse * 0.35;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: alpha),
            blurRadius: 32 + pulse * 24,
            spreadRadius: spread,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.03),
                ],
              ),
              border: Border.all(
                color: glowColor.withValues(alpha: 0.45 + pulse * 0.25),
                width: 1.2,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BatteryContent extends StatelessWidget {
  const _BatteryContent({
    required this.info,
    required this.historyMa,
    required this.glowColor,
    required this.pulse,
  });

  final BatteryInfo info;
  final List<double> historyMa;
  final Color glowColor;
  final double pulse;

  static const _invalidReading = -2147483648;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = _formatMicroAmps(info.currentMicroAmps);
    final power = info.chargingPowerW != null
        ? '${info.chargingPowerW!.toStringAsFixed(1)} W'
        : '—';

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _GlowingLevelRing(
                percent: info.levelPercent,
                glowColor: glowColor,
                pulse: pulse,
                charging: info.isCharging,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AnimatedMetricText(
                      value: info.status,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(
                            color: glowColor.withValues(alpha: 0.6),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${info.powerSource} · ${info.chargerProfile}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _GlowingSparkline(
            samplesMa: historyMa,
            glowColor: glowColor,
            charging: info.isCharging,
          ),
          const SizedBox(height: 18),
          _GlowMetricRow(
            glowColor: glowColor,
            items: [
              ('Current', current),
              ('Power', power),
              (
                'Voltage',
                info.voltageMv > 0 ? '${info.voltageMv} mV' : '—',
              ),
            ],
          ),
          const SizedBox(height: 14),
          _GlowMetricRow(
            glowColor: glowColor.withValues(alpha: 0.85),
            items: [
              (
                'I max',
                info.adapterMaxCurrentMicroAmps > 0
                    ? '${(info.adapterMaxCurrentMicroAmps / 1e6).toStringAsFixed(2)} A'
                    : '—',
              ),
              (
                'V max',
                info.adapterMaxVoltageMicroVolts > 0
                    ? '${(info.adapterMaxVoltageMicroVolts / 1e6).toStringAsFixed(2)} V'
                    : '—',
              ),
              (
                'P max',
                info.adapterMaxPowerW != null
                    ? '${info.adapterMaxPowerW!.toStringAsFixed(1)} W'
                    : '—',
              ),
            ],
          ),
          if (info.adapterLimitSource != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Limits: ${info.adapterLimitSource}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          const SizedBox(height: 12),
          _DetailList(info: info),
        ],
      ),
    );
  }

  static String _formatMicroAmps(int microAmps) {
    if (microAmps == _invalidReading) return 'N/A';
    final milli = microAmps / 1000.0;
    final sign = milli < 0 ? '' : '+';
    return '$sign${milli.toStringAsFixed(1)} mA';
  }
}

class _GlowingLevelRing extends StatelessWidget {
  const _GlowingLevelRing({
    required this.percent,
    required this.glowColor,
    required this.pulse,
    required this.charging,
  });

  final int percent;
  final Color glowColor;
  final double pulse;
  final bool charging;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: percent / 100),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, level, _) {
        return SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (charging)
                Container(
                  width: 96 + pulse * 10,
                  height: 96 + pulse * 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: glowColor.withValues(alpha: 0.35 + pulse * 0.25),
                        blurRadius: 24 + pulse * 16,
                        spreadRadius: 2 + pulse * 6,
                      ),
                    ],
                  ),
                ),
              SizedBox(
                width: 88,
                height: 88,
                child: CircularProgressIndicator(
                  value: level,
                  strokeWidth: 7,
                  backgroundColor: Colors.white12,
                  color: glowColor,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(
                '$percent%',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      shadows: charging
                          ? [
                              Shadow(
                                color: glowColor.withValues(alpha: 0.8),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedMetricText extends StatelessWidget {
  const _AnimatedMetricText({required this.value, this.style});

  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.15),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        value,
        key: ValueKey(value),
        style: style,
      ),
    );
  }
}

class _GlowMetricRow extends StatelessWidget {
  const _GlowMetricRow({
    required this.glowColor,
    required this.items,
  });

  final Color glowColor;
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: glowColor.withValues(alpha: 0.06),
                border: Border.all(color: glowColor.withValues(alpha: 0.2)),
                boxShadow: [
                  BoxShadow(
                    color: glowColor.withValues(alpha: 0.12),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    items[i].$1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _AnimatedMetricText(
                    value: items[i].$2,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _GlowingSparkline extends StatelessWidget {
  const _GlowingSparkline({
    required this.samplesMa,
    required this.glowColor,
    required this.charging,
  });

  final List<double> samplesMa;
  final Color glowColor;
  final bool charging;

  @override
  Widget build(BuildContext context) {
    if (samplesMa.isEmpty) {
      return SizedBox(
        height: 52,
        child: Center(
          child: Text(
            'Buffering live stream…',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    final minV = samplesMa.reduce(math.min);
    final maxV = samplesMa.reduce(math.max);
    final span = (maxV - minV).abs() < 1 ? 1.0 : (maxV - minV);

    return SizedBox(
      height: 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < samplesMa.length; i++)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final sample = samplesMa[i];
                  final h =
                      ((sample - minV) / span) * constraints.maxHeight;
                  final color = sample >= 0 ? glowColor : Colors.orangeAccent;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    height: h.clamp(4, constraints.maxHeight),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          color.withValues(alpha: 0.9),
                          color.withValues(alpha: charging ? 0.35 : 0.55),
                        ],
                      ),
                      boxShadow: charging
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.45),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailList extends StatelessWidget {
  const _DetailList({required this.info});

  final BatteryInfo info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <(String, String)>[
      ('Health', info.health),
      (
        'State of health',
        info.stateOfHealthPercent != null ? '${info.stateOfHealthPercent}%' : '—',
      ),
      ('Cycles', info.cycleCount?.toString() ?? '—'),
      ('Charging state', info.chargingState),
      (
        'Temperature',
        info.temperatureC != null
            ? '${info.temperatureC!.toStringAsFixed(1)} °C'
            : '—',
      ),
      ('Chemistry', info.technology ?? '—'),
    ];

    return Column(
      children: rows
          .map(
            (row) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.$1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                  Text(row.$2, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}