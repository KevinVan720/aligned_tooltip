import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a tooltip in an [AlignedTooltipArea], which decides where in the
/// widget tree the tooltip goes. Here it scrolls below the app bar, instead of
/// being above everything like an [AlignedTooltip].
class TooltipAreaPage extends StatefulWidget {
  const TooltipAreaPage({super.key});

  @override
  State<TooltipAreaPage> createState() => _TooltipAreaPageState();
}

class _TooltipAreaPageState extends State<TooltipAreaPage> {
  final ScrollController _scrollController = ScrollController();
  final AlignedTooltipController _tooltipController =
      AlignedTooltipController();
  final TextEditingController _titleController = TextEditingController(
    text: 'Team lunch',
  );

  @override
  void dispose() {
    _scrollController.dispose();
    _tooltipController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Below the app bar'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: AlignedTooltipArea(
        // The scrim is only shown for modal tooltips. Both are empty while no
        // tooltip is open.
        builder: (context, tooltip, scrim) => Stack(
          fit: StackFit.expand,
          children: [
            ListView.builder(
              controller: _scrollController,
              itemCount: 24,
              itemBuilder: (context, index) => ListTile(
                title: Text('${index.toString().padLeft(2, '0')}:00'),
                trailing: index == 5 ? _buildEvent() : null,
              ),
            ),
            scrim,
            tooltip,
          ],
        ),
      ),
    );
  }

  Widget _buildEvent() {
    return AlignedTooltipEntry(
      controller: _tooltipController,
      // With the scroll controller, the tooltip can be larger than the space on
      // the screen: the user can scroll to the rest of it.
      scrollController: _scrollController,
      isModal: true,
      margin: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(16),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Event'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _tooltipController.hideTooltip,
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
      child: const Chip(
        avatar: Icon(Icons.edit_outlined),
        label: Text('Edit event'),
      ),
    );
  }
}
