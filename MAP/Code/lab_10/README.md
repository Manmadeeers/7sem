# Shoe Shop — laboratory 10 (BLoC)

The laboratory 4–5 catalog UI is backed by encrypted Hive storage.

Shared application state is managed only by `ShopBloc`, which extends
`Bloc<ShopEvent, ShopState>`. `MultiBlocProvider` exposes the BLoC at the root;
the instance is created once in `initState`, outside `build()`.

## BLoC structure

- `ShopStarted` performs asynchronous Hive initialization and produces
  `ShopLoadInProgress`, `ShopLoadSuccess`, or `ShopLoadFailure`.
- User selection, favorites, product CRUD, wrong-key demonstration, and Hive
  compaction are explicit immutable events.
- States and events use `Equatable`; success state collections are unmodifiable.
- Widgets render shared data with `BlocBuilder`/`BlocConsumer` and dispatch with
  `context.read<ShopBloc>().add(...)`.
- `BlocListener` handles navigation after a product save and displays operation
  errors as snackbars.

The remaining `setState` calls contain only local, short-lived UI state such as
the selected gallery page, form appearance controls, and platform-demo output.
No data owned by `ShopBloc` is changed through `setState`.

## Stored data

- `products` — image path, price, location, review count, description, sizes;
- `users` — Anna (customer), Max (manager), Admin (administrator);
- `favorites` — user/product relations and creation timestamps;
- `settings` — the selected user.

All four boxes use `HiveAesCipher` with a generated 256-bit key. The key is
saved separately in the application's internal support directory as
`shoe_shop_hive.key`. Only its short fingerprint is displayed in the UI.

## UI flow

- Switch users from the avatar menu in the catalog header.
- Every user can add/remove/view their own favorites.
- A manager or administrator can open **Manage products** and create, view,
  edit, or delete catalog products. The store layer checks the role again.
- **Hive storage** can create a second random key and demonstrate the expected
  read failure on an isolated encrypted demo box.q
- **Compact Hive boxes** calls `compact()` for every box and reports the file
  size before and after. A compaction strategy is also configured when boxes
  are opened.

## Verification

```bash
flutter pub get
flutter analyze
flutter test
```

## Лабораторная №13. Тестирование Shoe Shop

Команды выполняются из директории `lab_10`. Для интеграционных тестов
выберите подключённое устройство или запущенный эмулятор Android.

```bash
flutter pub get
flutter test test/shop_actions_test.dart
flutter test test/widget_test.dart
flutter test
flutter devices
flutter test integration_test/shop_test.dart -d <device-id>
```

Команда `flutter test` выполняет все модульные и виджетные тесты из `test/`.
В последней команде замените `<device-id>` идентификатором из `flutter devices`.
Тесты используют репозитории в памяти. Данные каждого сценария создаются заново,
поэтому для проверок не нужны аккаунт Firebase и доступ к сети.

### Ответы на контрольные вопросы

1. **Unit-тест** проверяет отдельную функцию или класс в изоляции. Например,
   в `test/shop_actions_test.dart` проверяется, что при попытке покупателя
   удалить товар `ShopBloc` сообщает об отказе и сохраняет товар в каталоге.
2. **Widget-тест** строит интерфейс в тестовой среде Flutter и проверяет его
   реакцию на действия пользователя. В `test/widget_test.dart` метод
   `enterText` заполняет поля, `tap` нажимает кнопки, а `drag` перелистывает
   фотографии. После жеста тест проверяет номер открытой страницы галереи.
3. **Интеграционный тест** запускает приложение на устройстве или эмуляторе и
   проверяет совместную работу экранов, навигации, BLoC и репозиториев.
   В `integration_test/shop_test.dart` администратор создаёт товар и открывает
   его в каталоге, покупатель добавляет и удаляет товар из избранного,
   а менеджер входит в приложение, проверяет свой профиль и выходит.
4. **Mockito** позволяет подменить зависимость, задать её поведение через
   `when` и проверить вызовы через `verify`. В пяти тестах `ShopBloc` подмена
   сервиса аналитики позволяет проверить название события, параметры и число
   вызовов. При отказе в доступе тест проверяет отсутствие вызовов аналитики.

## Лабораторная №14. Анимации, вариант 13

1. Откройте каталог. В промобаннере последовательно появляются фон, тень,
   изображение обуви, текст скидки и кнопка **Buy Now**. В
   `lib/screens/catalog_screen.dart` пять интервалов одного контроллера
   управляют прозрачностью, масштабом и смещением.
2. Нажмите на сердце в карточке товара. `ScaleTransition` с явным
   `AnimationController` увеличивает и возвращает иконку к обычному размеру.
   `TweenAnimationBuilder` с `ColorTween` одновременно меняет её цвет.
3. Откройте товар и перелистните фото. В `detail_screen.dart` ширина и цвет
   индикатора меняются через `AnimatedContainer`. К нему применена кривая
   `ExponentialInCurve` из `lib/widgets/shop_animations.dart` по формуле
   `f(0) = 0`, для `t > 0` — `f(t) = 2^(10(t − 1))`. У миниатюр
   `AnimatedOpacity` меняет прозрачность, а `TweenAnimationBuilder<double>`
   плавно меняет масштаб.
4. Нажмите на размер и выберите другой на экране **Choose size**.
   В `size_screen.dart` второй явный контроллер через `RotationTransition`
   наклоняет обувь и возвращает её в исходное положение. Нажмите **Confirm size**.
   В карточке товара `AnimatedScale` выделит размер, затем `onEnd` покажет
   уведомление. При повторном подтверждении того же размера оно появится сразу.
5. Нажмите **Buy Now** в карточке товара. В `checkout_screen.dart` вторая
   ступенчатая анимация увеличивает фото, затем снизу по очереди появляются
   название, описание, сводка заказа, примечание и кнопка подтверждения.

Для проверки формулы, промежуточных кадров и вызова `onEnd` выполните
`flutter test test/animations_test.dart` из директории `lab_10`.
