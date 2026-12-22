import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:example/tooltip_area_page.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'aligned_tooltip example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const GalleryPage(),
    );
  }
}

/// Shows one example per card.
class GalleryPage extends StatelessWidget {
  const GalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('aligned_tooltip')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Example(
                title: 'Rich content',
                description: 'Hover or long press the icon.',
                child: RichContentExample(),
              ),
              const Example(
                title: 'Buttons in the tooltip',
                description: 'Opens with a tap and closes with a tap outside.',
                child: InteractiveExample(),
              ),
              const Example(
                title: 'Onboarding tip',
                description:
                    'A modal tooltip that only closes with its own button.',
                child: OnboardingExample(),
              ),
              const Example(
                title: 'Scrollable list',
                description: 'The list goes to the side that has space.',
                child: ListContentExample(),
              ),
              const Example(
                title: 'Custom tail and transition',
                description: 'A curved tail, and a bubble that pops up.',
                child: CustomLookExample(),
              ),
              const Example(
                title: 'Border',
                description: 'An outline that includes the tail.',
                child: BorderExample(),
              ),
              const DirectionExample(),
              Example(
                title: 'Below the app bar',
                description: 'An AlignedTooltipArea in a scrolling page.',
                child: FilledButton.tonal(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const TooltipAreaPage(),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card with the [title] and [description] of an example next to its [child].
class Example extends StatelessWidget {
  const Example({
    super.key,
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(description),
                ],
              ),
            ),
            const SizedBox(width: 16),
            child,
          ],
        ),
      ),
    );
  }
}

/// The content can be any widget. By default, the tooltip is shown when the
/// child is hovered with a mouse or long pressed.
class RichContentExample extends StatelessWidget {
  const RichContentExample({super.key});

  @override
  Widget build(BuildContext context) {
    return AlignedTooltip(
      content: Padding(
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Storage almost full',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              const LinearProgressIndicator(value: 0.9),
              const SizedBox(height: 8),
              const Text('13.5 GB of 15 GB used'),
            ],
          ),
        ),
      ),
      // Without the label, screen readers cannot tell what the icon is.
      child: const Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.info_outline, semanticLabel: 'Storage details'),
      ),
    );
  }
}

/// The tooltip stays open while its content is used.
class InteractiveExample extends StatelessWidget {
  const InteractiveExample({super.key});

  @override
  Widget build(BuildContext context) {
    void answer(String message) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }

    return AlignedTooltip(
      triggerMode: TooltipTriggerMode.tap,
      // How long the tooltip stays open after a tap.
      showDuration: const Duration(seconds: 10),
      content: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Was this helpful?'),
            IconButton(
              tooltip: 'Yes',
              icon: const Icon(Icons.thumb_up_outlined),
              onPressed: () => answer('Thank you!'),
            ),
            IconButton(
              tooltip: 'No',
              icon: const Icon(Icons.thumb_down_outlined),
              onPressed: () => answer('We will improve it.'),
            ),
          ],
        ),
      ),
      child: const Chip(label: Text('Feedback')),
    );
  }
}

/// Uses an [AlignedTooltipController] to show and hide the tooltip.
class OnboardingExample extends StatefulWidget {
  const OnboardingExample({super.key});

  @override
  State<OnboardingExample> createState() => _OnboardingExampleState();
}

class _OnboardingExampleState extends State<OnboardingExample> {
  final AlignedTooltipController _controller = AlignedTooltipController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlignedTooltip(
      controller: _controller,
      isModal: true,
      // The button only opens the tooltip through the controller.
      triggerMode: TooltipTriggerMode.manual,
      barrierColor: Colors.black38,
      barrierDismissible: false,
      backgroundColor: colors.primaryContainer,
      borderRadius: BorderRadius.circular(12),
      content: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Text(
                  'New: tap here to invite your team to this project.',
                ),
              ),
              TextButton(
                onPressed: _controller.hideTooltip,
                child: const Text('Got it'),
              ),
            ],
          ),
        ),
      ),
      child: FilledButton(
        onPressed: _controller.showTooltip,
        child: const Text('Start'),
      ),
    );
  }
}

/// Content that scrolls, or that uses a [LayoutBuilder], works as well.
class ListContentExample extends StatelessWidget {
  const ListContentExample({super.key});

  static const _people = [
    'Ada',
    'Alan',
    'Barbara',
    'Donald',
    'Edsger',
    'Grace',
    'John',
    'Katherine',
    'Margaret',
  ];

  @override
  Widget build(BuildContext context) {
    return AlignedTooltip(
      isModal: true,
      borderRadius: BorderRadius.circular(8),
      content: SizedBox(
        width: 200,
        height: 220,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final name in _people)
              ListTile(
                dense: true,
                leading: CircleAvatar(radius: 14, child: Text(name[0])),
                title: Text(name),
              ),
          ],
        ),
      ),
      child: const Chip(label: Text('9 people')),
    );
  }
}

/// Changes how the tooltip looks and how it appears.
class CustomLookExample extends StatelessWidget {
  const CustomLookExample({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlignedTooltip(
      triggerMode: TooltipTriggerMode.tap,
      preferredDirection: AxisDirection.left,
      backgroundColor: colors.tertiary,
      borderRadius: BorderRadius.circular(8),
      tailBuilder: AlignedTooltipInterface.defaultBezierTailBuilder,
      tailBaseWidth: 24,
      fadeInDuration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      animatedTransitionBuilder: (context, animation, child) =>
          ScaleTransition(scale: animation, child: child),
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text('Pop!', style: TextStyle(color: colors.onTertiary)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          Icons.celebration,
          color: colors.tertiary,
          semanticLabel: 'Celebrate',
        ),
      ),
    );
  }
}

/// An outlined tooltip without a shadow.
class BorderExample extends StatelessWidget {
  const BorderExample({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlignedTooltip(
      triggerMode: TooltipTriggerMode.tap,
      preferredDirection: AxisDirection.up,
      backgroundColor: colors.surface,
      borderSide: BorderSide(color: colors.primary, width: 2),
      borderRadius: BorderRadius.circular(8),
      elevation: 0,
      tailLength: 10,
      tailBaseWidth: 20,
      content: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text('Saved 5 minutes ago'),
      ),
      child: const Chip(label: Text('Draft')),
    );
  }
}

/// Lets the user pick the side the tooltip is placed on.
class DirectionExample extends StatefulWidget {
  const DirectionExample({super.key});

  @override
  State<DirectionExample> createState() => _DirectionExampleState();
}

class _DirectionExampleState extends State<DirectionExample> {
  AxisDirection _direction = AxisDirection.right;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Direction', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'The tooltip goes to the other side if there is no space.',
            ),
            const SizedBox(height: 12),
            SegmentedButton<AxisDirection>(
              showSelectedIcon: false,
              segments: [
                for (final direction in AxisDirection.values)
                  ButtonSegment(value: direction, label: Text(direction.name)),
              ],
              selected: {_direction},
              onSelectionChanged: (selection) =>
                  setState(() => _direction = selection.single),
            ),
            const SizedBox(height: 40),
            Center(
              child: AlignedTooltip(
                triggerMode: TooltipTriggerMode.tap,
                preferredDirection: _direction,
                content: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('On the side: ${_direction.name}'),
                ),
                child: const Chip(label: Text('Target')),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
