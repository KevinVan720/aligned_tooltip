# aligned_tooltip example

A gallery with one card per feature of
[aligned_tooltip](https://pub.dev/packages/aligned_tooltip). Run it with:

```sh
flutter run
```

| Example | Shows |
| --- | --- |
| Rich content | The defaults: hover with a mouse, long press on touch screens |
| Buttons in the tooltip | `triggerMode: TooltipTriggerMode.tap` and interactive content |
| Onboarding tip | `isModal`, `barrierDismissible: false` and an `AlignedTooltipController` |
| Scrollable list | A `ListView` as content |
| Custom tail and transition | `tailBuilder` and `animatedTransitionBuilder` |
| Direction | `preferredDirection`, and the fallback to the opposite side |
| Below the app bar | `AlignedTooltipArea` and `AlignedTooltipEntry` with a `scrollController` |

The code is in [lib/main.dart](lib/main.dart) and
[lib/tooltip_area_page.dart](lib/tooltip_area_page.dart).
