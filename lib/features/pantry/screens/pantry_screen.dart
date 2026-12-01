import 'package:flutter/material.dart';

import '../controllers/pantry_controller.dart';
import '../widgets/lot_card.dart';
import '../widgets/shopping_basket_icon.dart';
import '../widgets/pantry_feedback.dart';
import '../widgets/summary_view.dart';
import '../widgets/shopping_view.dart';
import 'backup_screen.dart';
import 'lot_detail_screen.dart';
import 'lot_form_screen.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key, required this.controller});
  final PantryController controller;
  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  int _tab = 0;
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _add() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LotFormScreen(controller: widget.controller),
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      final ready = c.isReady;
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Réserve',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 30),
          ),
          actions: [
            IconButton(
              tooltip: 'Sauvegardes',
              onPressed: ready && !c.busy
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BackupScreen(controller: c),
                      ),
                    )
                  : null,
              icon: const Icon(Icons.import_export),
            ),
            IconButton(
              tooltip: 'Actualiser',
              onPressed: c.busy ? null : c.load,
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _body(c),
            ),
          ),
        ),
        floatingActionButton: _tab == 0 && ready
            ? FloatingActionButton.extended(
                onPressed: c.busy ? null : _add,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un aliment'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (value) => setState(() => _tab = value),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.kitchen_outlined),
              selectedIcon: Icon(Icons.kitchen),
              label: 'Inventaire',
            ),
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Bilan',
            ),
            NavigationDestination(
              icon: ShoppingBasketIcon(),
              selectedIcon: ShoppingBasketIcon(filled: true),
              label: 'Courses',
            ),
          ],
        ),
      );
    },
  );
  Widget _body(PantryController c) {
    if (c.state == LoadState.loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Ouverture du garde-manger…'),
          ],
        ),
      );
    }
    if (c.state == LoadState.error) {
      return SingleChildScrollView(
        child: Notice(
          icon: Icons.cloud_off_outlined,
          title: 'Lecture impossible',
          text: c.error!,
          action: FilledButton.icon(
            onPressed: c.load,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ),
      );
    }
    if (_tab == 2) return ShoppingView(controller: c);
    final summary = c.summary;
    if (_tab == 1) return SummaryView(summary: summary);
    final lots = c.visible;
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          Text(
            'Moins oublier.\nMieux cuisiner.',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${summary.stockCount} lot(s) en stock • Vos aliments, au même endroit.',
          ),
          const SizedBox(height: 22),
          if (summary.stockCount > 0)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEADFED),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_outlined,
                    size: 32,
                    color: Color(0xFF49334D),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'À cuisiner d’abord',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${summary.soonCount} lot(s) à date sous 3 jours. ${summary.expiredCount} date(s) dépassée(s).',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          TextField(
            controller: _search,
            onChanged: c.setQuery,
            decoration: InputDecoration(
              hintText: 'Chercher un aliment, un lieu…',
              labelText: 'Rechercher',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: c.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        c.setQuery('');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: LotFilter.values
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter.label),
                        selected: c.filter == filter,
                        onSelected: (_) => c.setFilter(filter),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
          if (c.busy) const LinearProgressIndicator(),
          if (c.state == LoadState.empty)
            Notice(
              icon: Icons.inventory_2_outlined,
              title: 'Votre réserve commence ici',
              text:
                  'Ajoutez un premier aliment avec sa quantité, son lieu et sa date.',
              action: FilledButton(
                onPressed: c.busy ? null : _add,
                child: const Text('Ajouter mon premier aliment'),
              ),
            )
          else if (lots.isEmpty)
            Notice(
              icon: Icons.search_off,
              title: 'Aucun aliment pour ce filtre',
              text: 'Essayez un autre mot ou affichez tous les lots.',
              action: TextButton(
                onPressed: () {
                  _search.clear();
                  c.setQuery('');
                  c.setFilter(LotFilter.all);
                },
                child: const Text('Voir tous les lots'),
              ),
            )
          else ...[
            Text(
              '${lots.length} lot(s) • Dates les plus proches en premier',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            ...lots.map(
              (lot) => LotCard(
                lot: lot,
                now: c.clock(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LotDetailScreen(controller: c, id: lot.id),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
