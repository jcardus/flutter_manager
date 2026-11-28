import 'package:flutter/material.dart';
import 'package:manager/l10n/app_localizations.dart';
import '../../map/styles.dart';

class MapStyleSelector extends StatefulWidget {
  final int selectedStyleIndex;
  final bool mapReady;
  final Function(int) onStyleSelected;
  final bool geofencesLayer;
  final Function() onLayerSelected;
  final Function() onZoomIn;
  final Function() onZoomOut;
  final bool currentLocationLayer;
  final bool locatingCurrentLocation;
  final VoidCallback onCurrentLocationSelected;

  const MapStyleSelector({
    super.key,
    required this.selectedStyleIndex,
    required this.mapReady,
    required this.onStyleSelected,
    required this.geofencesLayer,
    required this.onLayerSelected,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.currentLocationLayer,
    required this.locatingCurrentLocation,
    required this.onCurrentLocationSelected,
  });

  @override
  State<MapStyleSelector> createState() => _MapStyleSelectorState();
}

class _MapStyleSelectorState extends State<MapStyleSelector>
    with SingleTickerProviderStateMixin {
  static const double _menuWidth = 228;

  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (_controller.isAnimating) {
      if (_controller.status == AnimationStatus.forward) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
      return;
    }
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      top: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => _ToggleButton(
                  expanded: _controller.value > 0.5,
                  onPressed: _toggleMenu,
                ),
              ),
              AnimatedBuilder(
                animation: _expandAnimation,
                builder: (context, child) {
                  final value = _expandAnimation.value;
                  return IgnorePointer(
                    ignoring: value < 0.95,
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: value,
                        child: Opacity(
                          opacity: value,
                          child: child,
                        ),
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _MenuPanel(
                    width: _menuWidth,
                    colorScheme: colorScheme,
                    child: _buildMenuBody(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuBody(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: Row(
            children: [
              Expanded(
                child: _ZoomButton(
                  icon: Icons.add,
                  onTap: widget.onZoomIn,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ZoomButton(
                  icon: Icons.remove,
                  onTap: widget.onZoomOut,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        _MenuRow(
          icon: widget.locatingCurrentLocation
              ? null
              : (widget.currentLocationLayer
                    ? Icons.my_location
                    : Icons.location_searching),
          leading: widget.locatingCurrentLocation
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                )
              : null,
          label: l10n.myLocation,
          selected: widget.currentLocationLayer,
          onTap: widget.locatingCurrentLocation
              ? null
              : widget.onCurrentLocationSelected,
        ),
        const Divider(height: 1),
        ...List.generate(MapStyles.configs.length, (index) {
          final config = MapStyles.configs[index];
          final isSelected = widget.selectedStyleIndex == index;
          return _MenuRow(
            icon: isSelected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            label: widget.mapReady || !isSelected
                ? config.getLocalizedName(context)
                : l10n.loading,
            selected: isSelected,
            onTap: () => widget.onStyleSelected(index),
          );
        }),
        const Divider(height: 1),
        _MenuRow(
          icon: widget.geofencesLayer
              ? Icons.check_box_outlined
              : Icons.check_box_outline_blank,
          label: 'Geofences',
          selected: widget.geofencesLayer,
          onTap: widget.onLayerSelected,
        ),
      ],
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final bool expanded;
  final VoidCallback onPressed;

  const _ToggleButton({
    required this.expanded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surface.withValues(alpha: 0.95),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 44,
          height: 44,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
                  child: child,
                ),
              );
            },
            child: Icon(
              expanded ? Icons.close : Icons.layers_outlined,
              key: ValueKey(expanded),
              size: 22,
              color: colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuPanel extends StatelessWidget {
  final double width;
  final ColorScheme colorScheme;
  final Widget child;

  const _MenuPanel({
    required this.width,
    required this.colorScheme,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colorScheme.surface.withValues(alpha: 0.97),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: width,
        child: child,
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ZoomButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 36,
          child: Icon(
            icon,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData? icon;
  final Widget? leading;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _MenuRow({
    this.icon,
    this.leading,
    required this.label,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected ? colorScheme.primary : colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            leading ??
                Icon(
                  icon,
                  size: 20,
                  color: color,
                ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: selected ? colorScheme.primary : null,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
