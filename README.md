# PTCardTabBar

[![CI Status](https://img.shields.io/travis/hussc/PTCardTabBar.svg?style=flat)](https://travis-ci.org/hussc/PTCardTabBar)
[![Version](https://img.shields.io/cocoapods/v/PTCardTabBar.svg?style=flat)](https://cocoapods.org/pods/PTCardTabBar)
[![License](https://img.shields.io/cocoapods/l/PTCardTabBar.svg?style=flat)](https://cocoapods.org/pods/PTCardTabBar)
[![Platform](https://img.shields.io/cocoapods/p/PTCardTabBar.svg?style=flat)](https://cocoapods.org/pods/PTCardTabBar)


## Screenshots

1             |  2
:-------------------------:|:-------------------------:
![](Screenshots/PTCardTabBar-1.png)  |  ![](Screenshots/PTCardTabBar-2.png)

## Example

To run the example project, clone the repo, and run `pod install` from the Example directory first.

## Badges

A badge is set either directly, or through a notification — useful when the code that knows the
count has no reference to the tab bar controller.

```swift
// Direct
cardTabBarController.customTabBar.setBadge(value: 3, at: 0)

// Par notification : les DEUX clés sont obligatoires, un userInfo incomplet est ignoré
// silencieusement. `index` est la position de l'onglet, `value` le compte affiché (0 efface).
NotificationCenter.default.post(
    name: .PTCardTabBarBadgeNotification,
    object: nil,
    userInfo: ["index": 0, "value": 3]
)
```

Les deux valeurs doivent être des `Int`. L'observateur est posé par
`PTCardTabBarController.viewDidLoad`, donc la notification n'a d'effet qu'une fois la vue du
contrôleur chargée.

## Colonne système (iPhone Duo)

Sur iPhone Duo, iOS range ses barres dans une colonne sur le côté. La barre peut s'y poser à la
verticale. C'est **éteint par défaut** :

```swift
cardTabBarController.followsSystemColumn = true
// Facultatif : place à garder sous la barre pour un bouton de l'app, la même sur tous les onglets.
cardTabBarController.columnBottomInset = 72
```

⚠️ Dans la colonne, plus rien n'est réservé en bas des écrans (`additionalSafeAreaInsets` à zéro).
Avant d'allumer, vérifier qu'aucune vue de l'app n'est posée dans cette marge.

Sans effet sur les autres appareils, et sur les `PTCardTabBar` posées hors du contrôleur.

## Requirements

## Installation

PTCardTabBar is available through [CocoaPods](https://cocoapods.org). To install
it, simply add the following line to your Podfile:

```ruby
pod 'PTCardTabBar'
```

## Author

hussc, hus.sc@aol.com

## License

PTCardTabBar is available under the MIT license. See the LICENSE file for more info.
