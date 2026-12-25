import 'package:material_ui/material_ui.dart';
import '../../models/social.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

class GearScreen extends StatelessWidget {
  const GearScreen({super.key});

  void _openAddGear(BuildContext context, VoltRunState state) {
    final brandCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final nickCtrl = TextEditingController();
    final maxCtrl = TextEditingController(text: '600');
    GearType type = GearType.shoe;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Add Gear'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<GearType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: const [
                  DropdownMenuItem(value: GearType.shoe, child: Text('Running Shoe')),
                  DropdownMenuItem(value: GearType.bike, child: Text('Bike')),
                ],
                onChanged: (v) {
                  if (v != null) setDialog(() => type = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Brand (e.g. Nike)')),
              const SizedBox(height: 10),
              TextField(controller: modelCtrl, decoration: const InputDecoration(labelText: 'Model (e.g. Alphafly 3)')),
              const SizedBox(height: 10),
              TextField(controller: nickCtrl, decoration: const InputDecoration(labelText: 'Nickname')),
              const SizedBox(height: 10),
              TextField(
                controller: maxCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Max Distance Alert (km)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (brandCtrl.text.trim().isEmpty || modelCtrl.text.trim().isEmpty) return;
                await state.saveGear(
                  GearItem(
                    id: 'gear_${DateTime.now().microsecondsSinceEpoch}',
                    type: type,
                    brand: brandCtrl.text.trim(),
                    model: modelCtrl.text.trim(),
                    nickname: nickCtrl.text.trim().isEmpty ? 'Primary' : nickCtrl.text.trim(),
                    maxKm: double.tryParse(maxCtrl.text) ?? 600,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gear Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _openAddGear(context, state),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: state.gear.length,
        itemBuilder: (context, i) {
          final g = state.gear[i];
          final barColor = g.needsReplacementWarning
              ? AppColors.coral
              : (g.isRetired ? p.textTertiary : AppColors.volt);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: g.needsReplacementWarning ? AppColors.coral : p.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      g.type == GearType.shoe
                          ? Icons.directions_run_rounded
                          : Icons.directions_bike_rounded,
                      color: barColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${g.brand} ${g.model}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          Text(
                            '${g.nickname}${g.isDefault ? ' · Default' : ''}${g.isRetired ? ' · Retired' : ''}',
                            style: TextStyle(fontSize: 12, color: p.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (val) async {
                        if (val == 'default') {
                          await state.saveGear(g.copyWith(isDefault: true, isRetired: false));
                        } else if (val == 'retire') {
                          await state.saveGear(g.copyWith(isRetired: !g.isRetired, isDefault: false));
                        } else if (val == 'delete') {
                          await state.deleteGear(g.id);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'default', child: Text('Set Default')),
                        PopupMenuItem(
                          value: 'retire',
                          child: Text(g.isRetired ? 'Reactivate' : 'Retire'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete', style: TextStyle(color: AppColors.coral)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: g.wearRatio,
                    minHeight: 8,
                    backgroundColor: p.elevated,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '${g.currentKm.toStringAsFixed(1)} / ${g.maxKm.round()} km',
                      style: AppTheme.tabular(
                        const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ),
                    const Spacer(),
                    if (g.needsReplacementWarning)
                      const Text(
                        'Replace Soon (>80%)',
                        style: TextStyle(
                          color: AppColors.coral,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    else
                      Text(
                        '${(g.wearRatio * 100).round()}% used',
                        style: TextStyle(fontSize: 11.5, color: p.textTertiary),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
