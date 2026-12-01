---
brief: В этом руководстве объясняется, как собирать и запускать игры и приложения на устройствах iOS в Defold.
github: https://github.com/defold/doc
layout: manual
locale: ru
title: Разработка в Defold для платформы iOS
toc:
- Разработка для iOS
- Процесс подписи кода у Apple
- Разработка с использованием бесплатного аккаунта Apple developer
- anchor: creating-an-ios-application-bundle
  title: Создание iOS application bundle
- anchor: high-refresh-rates
  title: Высокая частота обновления экрана
- anchor: home-indicator-behavior
  title: Поведение Home Indicator
- anchor: reserved-areas-and-rotation
  title: Зарезервированные области и поворот
- Пользовательский Info.plist и обнаружение локальных целей
- Установка и запуск бандла на подключенном iPhone
- anchor: creating-a-storyboard
  title: Создание storyboard
- Создание icon asset catalog
- Установка iOS application bundle
- Информация Export Compliance
- FAQ
---

# Разработка для iOS

<div class='sidenote' markdown='1'>
Бандлинг игры для iOS доступен только в версии редактора Defold для Mac.
</div>

iOS требует, чтобы _любое_ приложение, которое вы собираете и хотите запускать на телефоне или планшете, _обязательно_ было подписано сертификатом и provisioning profile, выданными Apple. В этом руководстве описаны шаги, необходимые для создания iOS-бандла вашей игры. Во время разработки часто предпочтительнее запускать игру через [development app](/ru/manuals/dev-app), поскольку это позволяет использовать hot reload контента и кода прямо на устройстве.

## Процесс подписи кода у Apple

Безопасность, связанная с iOS-приложениями, состоит из нескольких компонентов. Доступ к необходимым инструментам можно получить, зарегистрировавшись в [Apple iOS Developer Program](https://developer.apple.com/programs/). После регистрации перейдите в [Apple Developer Member Center](https://developer.apple.com/membercenter/index.action).

![Apple Member Center](/manuals/images/ios/apple_member_center.png)

Раздел *Certificates, Identifiers & Profiles* содержит все инструменты, которые вам нужны. Здесь можно создавать, удалять и редактировать:

Certificates
: Выданные Apple криптографические сертификаты, идентифицирующие вас как разработчика. Можно создавать сертификаты для разработки или для продакшна. Сертификаты разработчика позволяют тестировать некоторые функции, например механизм встроенных покупок, в sandbox-среде. Продакшн-сертификаты используются для подписи финального приложения перед загрузкой в App Store. Сертификат нужен для подписи приложений до того, как их можно будет установить на устройство для тестирования.

Identifiers
: Идентификаторы для различных целей. Можно регистрировать wildcard-идентификаторы (например, `some.prefix.*`), которые могут использоваться несколькими приложениями. App ID могут содержать информацию о сервисах приложения, например о включенной интеграции с Passbook, Game Center и т.д. Такие App ID не могут быть wildcard-идентификаторами. Чтобы сервисы приложения работали, *bundle identifier* вашего приложения должен совпадать с идентификатором App ID.

Devices
: Каждое устройство для разработки должно быть зарегистрировано по своему UDID (Unique Device IDentifier, см. ниже).

Provisioning Profiles
: Provisioning profile связывают сертификаты с App ID и списком устройств. Они определяют, какое приложение, какого разработчика и на каких устройствах может быть установлено.

При подписи игр и приложений в Defold вам нужны действительный сертификат и действительный provisioning profile.

<div class='sidenote' markdown='1'>
Часть действий, которые доступны на странице Member Center, можно выполнять и из среды разработки Xcode, если она у вас установлена.
</div>

Device identifier (UDID)
: UDID устройства iOS можно узнать, подключив устройство к компьютеру по Wi-Fi или кабелю. Откройте Xcode и выберите <kbd>Window ▸ Devices and Simulators</kbd>. Серийный номер и идентификатор будут показаны после выбора устройства.

  ![xcode devices](/manuals/images/ios/xcode_devices.png)

  Если Xcode не установлен, идентификатор можно найти в iTunes. Нажмите на значок устройств и выберите свое устройство.

  ![itunes devices](/manuals/images/ios/itunes_devices.png)

  1. На странице *Summary* найдите *Serial Number*.
  2. Нажмите на *Serial Number* один раз, чтобы поле изменилось на *UDID*. Если нажимать дальше, будут отображаться разные сведения об устройстве. Просто продолжайте нажимать, пока не появится *UDID*.
  3. Щелкните правой кнопкой мыши по длинной строке UDID и выберите <kbd>Copy</kbd>, чтобы скопировать идентификатор в буфер обмена и затем легко вставить его в поле UDID при регистрации устройства в Apple Developer Member Center.

## Разработка с использованием бесплатного аккаунта Apple developer

Начиная с Xcode 7 любой может установить Xcode и бесплатно разрабатывать под реальные устройства. Регистрироваться в iOS Developer Program не обязательно. Вместо этого Xcode автоматически выдаст вам сертификат разработчика (действует 1 год) и provisioning profile для вашего приложения (действует 1 неделю) на конкретном устройстве.

1. Подключите устройство.
2. Установите Xcode.
3. Добавьте в Xcode новую учетную запись и войдите с помощью Apple ID.
4. Создайте новый проект. Самый простой вариант `Single View App` подойдет.
5. Выберите свою `Team` (она будет создана автоматически) и задайте bundle identifier приложения.

<div class='important' markdown='1'>
Запишите bundle identifier, так как в проекте Defold нужно использовать точно такой же bundle identifier.
</div>

6. Убедитесь, что Xcode создал для приложения *Provisioning Profile* и *Signing Certificate*.

   ![](/manuals/images/ios/xcode_certificates.png)

7. Соберите приложение на устройстве. При первом запуске Xcode попросит включить Developer mode и подготовит устройство для отладки. Это может занять некоторое время.
8. Когда вы убедитесь, что приложение работает, найдите его на диске. Путь к сборке можно увидеть в Build report в `Report Navigator`.

   ![](/manuals/images/ios/app_location.png)

9. Найдите приложение, щелкните по нему правой кнопкой мыши и выберите <kbd>Show Package Contents</kbd>.

   ![](/manuals/images/ios/app_contents.png)

10. Скопируйте файл `embedded.mobileprovision` в удобное место на диске.

   ![](/manuals/images/ios/free_provisioning.png)

Этот provisioning-файл можно использовать вместе с вашей code signing identity для подписи приложений в Defold в течение одной недели.

Когда срок действия provisioning profile истечет, нужно снова собрать приложение в Xcode и получить новый временный provisioning-файл, как описано выше.

## Создание iOS application bundle {#creating-an-ios-application-bundle}

Когда у вас есть code signing identity и provisioning profile, можно создавать самостоятельный application bundle для игры из редактора. Просто выберите в меню <kbd>Project ▸ Bundle... ▸ iOS Application...</kbd>.

![Signing iOS bundle](/manuals/images/ios/sign_bundle.png)

Выберите свою code signing identity, укажите mobile provisioning file и вариант сборки (Debug или Release). При необходимости можно снять флажок `Sign application`, чтобы пропустить процесс подписи и выполнить его вручную позже. Установите флажок `Simulator`, чтобы вместо сборки для устройства создать сборку `arm64_sim-ios` для симулятора iOS.

<div class='important' markdown='1'>
Сборки для симулятора работают только в симуляторе iOS на Mac с Apple Silicon. Они всегда подписываются ad-hoc, поэтому при установленном флажке `Simulator` параметры подписи, установки и запуска недоступны. Установите сборку с помощью `xcrun simctl`, как описано ниже.
</div>

Нажмите *Create Bundle*, после чего будет предложено выбрать место на компьютере, куда будет сохранен бандл.

![ipa iOS application bundle](/manuals/images/ios/ipa_file.png)

Иконку приложения, launch screen storyboard и другие параметры вы задаете в файле настроек проекта *game.project* в [разделе iOS](/ru/manuals/project-settings/#ios).

### Высокая частота обновления экрана {#high-refresh-rates}

Включите **iOS → Use High Refresh Rate** в *game.project* для отрисовки с частотой выше 60 Гц на поддерживаемых дисплеях, вплоть до 120 Гц на устройствах с ProMotion. Defold запрашивает частоту из **Display → Update Frequency**. Чтобы запросить максимальную частоту дисплея, укажите `0`. iOS может выбрать ближайшую поддерживаемую частоту, например 80 Гц при запросе 90 Гц.

Если настройка включена, стандартный файл *Info.plist* Defold разрешает высокую частоту обновления на iPhone. Если вы используете собственный *Info.plist*, добавьте в его основной словарь следующие строки:

```xml
<key>CADisableMinimumFrameDurationOnPhone</key>
<true/>
```

По умолчанию эта настройка выключена. Повышение частоты кадров может увеличить энергопотребление.

### Поведение Home Indicator {#home-indicator-behavior}

В разделе *iOS* файла *game.project* можно выбрать *Home Indicator Mode*. Значение по умолчанию, *Deferred*, защищает все края экрана и требует двух свайпов для возврата на главный экран. Выберите *System*, чтобы использовать обычные системные жесты, включая возврат на главный экран одним свайпом.

Выберите *Auto Hide*, чтобы использовать обычные системные жесты и дополнительно запросить автоматическое скрытие Home Indicator. Этот режим можно задать прямо в *game.project*:

```ini
[ios]
home_indicator_mode = auto_hide
```

Пересоберите бандл и проверьте его на устройстве с Home Indicator. iOS сама решает, когда индикатор видим; выбор *Auto Hide* не гарантирует постоянного скрытия. В iOS 26 и новее система может скрывать его как в *System*, так и в *Auto Hide*. Все значения и поведение жестов описаны в разделе [Home Indicator Mode](/ru/manuals/project-settings/#home-indicator-mode).

### Зарезервированные области и поворот {#reserved-areas-and-rotation}

`window.get_reserved_areas()` сообщает о вырезах камеры и Dynamic Island на iOS 27.1 и новее, включая отступы взаимодействия UIKit. Переходы ориентации iOS также отправляют `window.WINDOW_EVENT_RESIZED`, включая повороты, при которых размеры окна и отступы безопасной области не меняются. Обновляйте размещение UI, зависящее от этих областей, в каждом callback изменения размера. Координаты, ограничения и пример обновления см. в разделе [Зарезервированные области экрана](/ru/manuals/porting-guidelines/#reserved-screen-areas).

### Пользовательский Info.plist и обнаружение локальных целей

Встроенный iOS-файл `Info.plist` содержит службу Bonjour и описание использования локальной сети, необходимые для автоматического обнаружения целей редактором в нерелизных сборках. Пользовательский `Info.plist` заменяет этот встроенный базовый манифест. Если пользовательский манифест используется в отладочной сборке и вам нужны обнаружение целей, профилирование, hot reload или передача логов по локальной сети, добавьте следующие записи:

```xml
{% raw %}{{^variant_release}}{% endraw %}
<key>NSBonjourServices</key>
<array>
    <string>_defold._tcp</string>
</array>
<key>NSLocalNetworkUsageDescription</key>
<string>Discover Defold targets on the local network.</string>
{% raw %}{{/variant_release}}{% endraw %}
```

Условие Mustache исключает записи обнаружения из релизных бандлов. Строка описания использования показывается пользователю iOS, поэтому её можно изменить или локализовать. Удаляйте условие только в том случае, если само релизное приложение использует ту же службу Bonjour и функциональность локальной сети.

{% include shared/ru/build-variants.md %}

## Установка и запуск бандла на подключенном iPhone

Можно установить и запустить собранный бандл, используя флажки редактора `Install on connected device` и `Launch installed app` в диалоге Bundle:

![Install and launch iOS bundle](/manuals/images/ios/install_and_launch.png)

Для работы этой функции должен быть установлен консольный инструмент [ios-deploy](https://github.com/ios-control/ios-deploy). Проще всего установить его через Homebrew:
```
$ brew install ios-deploy
```

Если редактор не может определить путь установки инструмента ios-deploy, его нужно указать вручную в [Preferences](/ru/manuals/editor-preferences/#tools).

### Создание storyboard {#creating-a-storyboard}

Файл storyboard создается в Xcode. Запустите Xcode и создайте новый проект. Выберите iOS и Single View App:

![Create project](/manuals/images/ios/xcode_create_project.png)

Нажмите Next и перейдите к настройке проекта. Укажите Product Name:

![Project settings](/manuals/images/ios/xcode_storyboard_create_project_settings.png)

Нажмите Create для завершения. Проект создан, и можно переходить к созданию storyboard:

![The project view](/manuals/images/ios/xcode_storyboard_project_view.png)

Перетащите изображение, чтобы импортировать его в проект. Затем выберите `Assets.xcassets` и поместите изображение в `Assets.xcassets`:

![Add image](/manuals/images/ios/xcode_storyboard_add_image.png)

Откройте `LaunchScreen.storyboard` и нажмите кнопку плюс (<kbd>+</kbd>). Введите `imageview`, чтобы найти компонент ImageView.

![Add image view](/manuals/images/ios/xcode_storyboard_add_imageview.png)

Перетащите компонент Image View на storyboard:

![Add to storyboard](/manuals/images/ios/xcode_storyboard_add_imageview_to_storyboard.png)

Выберите изображение, которое вы ранее добавили в `Assets.xcassets`, в выпадающем списке Image:

![](/manuals/images/ios/xcode_storyboard_select_image.png)

Разместите изображение и внесите любые другие нужные изменения, например добавьте Label или другой UI-элемент. Когда всё будет готово, установите активную схему **Any iOS Device (arm64)** (или **Generic iOS Device**) и выберите **Product ▸ Build**. Defold поддерживает iOS 15.0 и новее на 64-битных устройствах, поэтому оставьте deployment target не ниже 15.0. Дождитесь окончания сборки.

Если вы используете изображения в storyboard, они не будут автоматически включены в `LaunchScreen.storyboardc`. Используйте поле `Bundle Resources` в *game.project*, чтобы включить эти ресурсы.
Например, создайте в проекте Defold папку `LaunchScreen` и внутри нее папку `ios` (`ios` нужна, чтобы включать эти файлы только в iOS-бандлы), затем положите файлы в `LaunchScreen/ios/`. Добавьте этот путь в `Bundle Resources`.

![](/manuals/images/ios/bundle_res.png)

Последний шаг — скопировать скомпилированный файл `LaunchScreen.storyboardc` в ваш проект Defold. Откройте Finder по следующему пути и скопируйте `LaunchScreen.storyboardc` в проект Defold:

    /Library/Developer/Xcode/DerivedData/YOUR-PRODUCT-NAME-cbqnwzfisotwygbybxohrhambkjy/Build/Intermediates.noindex/YOUR-PRODUCT-NAME.build/Debug-iphonesimulator/YOUR-PRODUCT-NAME.build/Base.lproj/LaunchScreen.storyboardc

<div class='sidenote' markdown='1'>
Пользователь форума Sergey Lerg подготовил [видеоруководство, показывающее этот процесс](https://www.youtube.com/watch?v=6jU8wGp3OwA&feature=emb_logo).
</div>

Когда у вас будет файл storyboard, вы сможете указать его в *game.project*.


### Создание icon asset catalog

Использование asset catalog — предпочтительный для Apple способ управления иконками приложения. Фактически только так можно предоставить иконку, используемую в листинге App Store. Asset catalog создается так же, как storyboard, через Xcode. Запустите Xcode и создайте новый проект. Выберите iOS и Single View App:

![Create project](/manuals/images/ios/xcode_create_project.png)

Нажмите Next и перейдите к настройке проекта. Укажите Product Name:

![Project settings](/manuals/images/ios/xcode_icons_create_project_settings.png)

Нажмите Create для завершения. Проект создан, и можно переходить к созданию asset catalog:

![The project view](/manuals/images/ios/xcode_icons_project_view.png)

Перетащите изображения в пустые ячейки, соответствующие различным поддерживаемым размерам иконок:

![Add icons](/manuals/images/ios/xcode_icons_add_icons.png)

<div class='sidenote' markdown='1'>
Не добавляйте иконки для Notifications, Settings или Spotlight.
</div>

Когда все будет готово, установите активную схему `Build -> Any iOS Device (arm64)` (или `Generic iOS Device`) и выберите <kbd>Product</kbd> -> <kbd>Build</kbd>. Дождитесь окончания сборки.

<div class='sidenote' markdown='1'>
Убедитесь, что сборка выполняется для `Any iOS Device (arm64)` или `Generic iOS Device`, иначе при загрузке билда вы получите ошибку `ERROR ITMS-90704`.
</div>

![Build project](/manuals/images/ios/xcode_icons_build.png)

Последний шаг — скопировать скомпилированный файл `Assets.car` в проект Defold. Откройте Finder по следующему пути и скопируйте `Assets.car` в проект Defold:

    /Library/Developer/Xcode/DerivedData/YOUR-PRODUCT-NAME-cbqnwzfisotwygbybxohrhambkjy/Build/Products/Debug-iphoneos/Icons.app/Assets.car

Когда у вас будет файл asset catalog, его и иконки можно будет указать в *game.project*:

![Add icon and asset catalog to game.project](/manuals/images/ios/defold_icons_game_project.png)

<div class='sidenote' markdown='1'>
Иконку App Store не нужно указывать в *game.project*. Она автоматически извлекается из файла `Assets.car` при загрузке в iTunes Connect.
</div>


## Установка iOS application bundle

Редактор создает файл *.ipa*, который является iOS application bundle. Чтобы установить его на устройство, можно использовать один из следующих инструментов:

* Xcode через окно `Devices and Simulators`
* консольный инструмент [`ios-deploy`](https://github.com/ios-control/ios-deploy)
* [`Apple Configurator 2`](https://apps.apple.com/us/app/apple-configurator-2/) из macOS App Store
* iTunes

Также можно использовать консольный инструмент `xcrun simctl` для работы с iOS simulator, доступными через Xcode:

```
# show a list of available devices
xcrun simctl list

# boot an iPhone X simulator
xcrun simctl boot "iPhone X"

# install your.app to a booted simulator
xcrun simctl install booted your.app

# launch the simulator
open /Applications/Xcode.app/Contents/Developer/Applications/Simulator.app
```

{% include shared/ru/apple-privacy-manifest.md %}


## Информация Export Compliance

Когда вы отправляете игру в App Store, вам будет предложено указать информацию Export Compliance относительно использования шифрования в приложении. [Apple объясняет, почему это требуется](https://developer.apple.com/documentation/security/complying_with_encryption_export_regulations):

"When you submit your app to TestFlight or the App Store, you upload your app to a server in the United States. If you distribute your app outside the U.S. or Canada, your app is subject to U.S. export laws, regardless of where your legal entity is based. If your app uses, accesses, contains, implements, or incorporates encryption, this is considered an export of encryption software, which means your app is subject to U.S. export compliance requirements, as well as the import compliance requirements of the countries where you distribute your app."

Игровой движок Defold использует шифрование для следующих целей:

* Выполнение запросов по защищенным каналам (например, HTTPS и SSL)
* Защита Lua-кода авторским правом (чтобы предотвратить копирование)

Эти варианты использования шифрования в движке Defold освобождены от требований по предоставлению документов Export Compliance в соответствии с законодательством США и Европейского союза. Большинство проектов на Defold останутся освобожденными от этих требований, но добавление других криптографических методов может изменить этот статус. Вы обязаны самостоятельно убедиться, что проект соответствует требованиям этих законов и правилам App Store. Дополнительную информацию см. в документе Apple [Export Compliance Overview](https://help.apple.com/app-store-connect/#/dev88f5c7bf9).

Если вы считаете, что ваш проект освобожден от этих требований, установите ключ [`ITSAppUsesNonExemptEncryption`](https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption) в `False` в `Info.plist` проекта. Подробнее см. в [Application Manifests](/ru/manuals/extensions-manifest-merge-tool).

## FAQ
{% include shared/ru/ios-faq.md %}