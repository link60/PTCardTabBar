//
//  TabBarControllerViewController.swift
//  SketchNUR
//
//  Created by Hussein Al-Ryalat on 11/12/18.
//  Copyright © 2018 SketchMe. All rights reserved.
//

import UIKit

open class PTCardTabBarController: UITabBarController, CardTabBarDelegate {
    
    @IBInspectable public var tintColor: UIColor? {
        didSet {
            customTabBar.tintColor = tintColor
            customTabBar.reloadAppearance()
        }
    }
    
    open lazy var customTabBar: PTCardTabBar = {
        return PTCardTabBar(glassMode: self.glassMode)
    }()
    
    open func hideTabBar() {
        UIView.animate(withDuration: 0.3, animations: {
            self.customTabBar.alpha = 0
        }, completion: { finished in
            // Un showTabBar() arrivé pendant les 0,3 s interrompt cette animation, et sa completion
            // est alors appelée avec finished == false. Sans ce test, elle masquait une barre qu'on
            // venait de réafficher : alpha à 1 mais isHidden, donc invisible et non interactive.
            guard finished else { return }
            self.customTabBar.isHidden = true
        })
    }
    
    @objc open func showTabBar() {
        self.customTabBar.isHidden = false
        UIView.animate(withDuration: 0.3, animations: {
            self.customTabBar.alpha = 1
        }, completion: nil)
    }
    
    fileprivate(set) lazy var smallBottomView: UIView = {
        let anotherSmallView = UIView()
        anotherSmallView.backgroundColor = .clear
        anotherSmallView.translatesAutoresizingMaskIntoConstraints = false
        
        return anotherSmallView
    }()
    
    override open var selectedIndex: Int {
        didSet {
            customTabBar.select(at: selectedIndex, notifyDelegate: false)
        }
    }
    
    override open var selectedViewController: UIViewController? {
        didSet {
            customTabBar.select(at: selectedIndex, notifyDelegate: false)
        }
    }
    
    @IBInspectable public var bottomSpacing: CGFloat = 20
    /// Hauteur de la barre.
    ///
    /// Elle n'était lue qu'une fois, à `viewDidLoad` : la modifier ensuite n'avait aucun effet, ce
    /// qui interdisait notamment de la faire suivre les réglages de taille de texte. Elle met
    /// désormais à jour la contrainte, l'ancrage du bas et `additionalSafeAreaInsets`.
    ///
    /// Le pod ne l'adapte **pas** de lui-même au Dynamic Type : la hauteur de cette barre flottante
    /// pilote `additionalSafeAreaInsets`, donc le cadrage de tous les écrans enfants. C'est un choix
    /// de mise en page qui appartient à l'application — qui peut désormais l'exprimer, par exemple
    /// avec `UIFontMetrics.default.scaledValue(for:)`.
    @IBInspectable public var tabBarHeight: CGFloat = 70 {
        didSet {
            guard isViewLoaded, tabBarHeight != oldValue else { return }
            heightConstraint?.constant = tabBarHeight
            smallBottomViewTopConstraint?.constant = tabBarHeight
            additionalSafeAreaInsets = reservedInsets
            view.setNeedsLayout()
        }
    }
    @IBInspectable public var leftSpacing: CGFloat = 20
    @IBInspectable public var rightSpacing: CGFloat = 20
    @IBInspectable public var glassMode: Int = 0 {
        didSet {
            customTabBar.glassMode = glassMode
        }
    }
    @IBInspectable public var mainColor: UIColor = .tertiarySystemBackground  {
        didSet {
            customTabBar.mainColor = mainColor
        }
    }
    
    public var border: (UIColor, Int) = (.clear, 0) {
        didSet {
            customTabBar.border = border
        }
    }
    
    fileprivate var leadingConstraint: NSLayoutConstraint!
    fileprivate var trailingConstraint: NSLayoutConstraint!
    fileprivate var heightConstraint: NSLayoutConstraint?
    fileprivate var smallBottomViewTopConstraint: NSLayoutConstraint?
    /// Les contraintes de la barre horizontale, puis celles de la barre dans la colonne : jamais
    /// les deux jeux actifs ensemble.
    fileprivate var bottomConstraints: [NSLayoutConstraint] = []
    fileprivate var columnConstraints: [NSLayoutConstraint] = []
    fileprivate var columnBottomConstraint: NSLayoutConstraint?
    
    /// Range la barre, à la verticale, dans la colonne que le système réserve aux siennes sur iPhone
    /// Duo. Sans effet là où il n'y a pas de colonne.
    ///
    /// Éteint par défaut : dans la colonne, plus rien n'est réservé en bas, or une app peut avoir
    /// posé ses propres vues dans cette marge. À elle de vérifier avant d'allumer.
    public var followsSystemColumn = false {
        didSet {
            if isViewLoaded { updateTabBarPlacement() }
        }
    }
    
    /// Place laissée sous la barre dans la colonne, pour un bouton de l'app. À garder identique sur
    /// tous les onglets, même ceux qui n'ont pas ce bouton : la barre ne doit pas bouger sous le
    /// doigt quand on change d'onglet. Sans effet hors de la colonne.
    public var columnBottomInset: CGFloat = 0 {
        didSet { columnBottomConstraint?.constant = -(bottomSpacing + columnBottomInset) }
    }
    
    /// Côté de la colonne système, `nil` quand il n'y en a pas ou que l'app ne la suit pas.
    fileprivate var systemColumnEdge: NSDirectionalRectEdge? {
        guard followsSystemColumn, #available(iOS 27.1, *) else { return nil }
        switch traitCollection.verticalBarEdge {
        case .leading: return .leading
        case .trailing: return .trailing
        default: return nil
        }
    }
    
    /// Vrai après `setCardTabBarHidden(true)`, qui rend aussi la place de la barre.
    fileprivate var isCardTabBarRemoved = false
    
    /// Place à réserver sous les écrans enfants. Dans la colonne, la barre ne recouvre plus rien.
    fileprivate var reservedInsets: UIEdgeInsets {
        guard !isCardTabBarRemoved, customTabBar.columnEdge == nil else { return .zero }
        return UIEdgeInsets(top: 0, left: 0, bottom: tabBarHeight + bottomSpacing, right: 0)
    }
    
    /// Pose la barre dans la colonne système, ou la remet en bas.
    ///
    /// Tout le mode vertical tient ici : `leftSpacing`, `rightSpacing` et `redrawCustomTabBar`
    /// restent utilisables, ils règlent des contraintes inactives.
    fileprivate func updateTabBarPlacement() {
        let edge = systemColumnEdge
        guard edge != customTabBar.columnEdge else { return }
        // Sans animation : les boutons glisseraient depuis une mise en page intermédiaire.
        UIView.performWithoutAnimation { customTabBar.columnEdge = edge }
        
        NSLayoutConstraint.deactivate(columnConstraints + bottomConstraints)
        if let edge {
            // Au bord de l'écran et non centrée dans la zone sûre : c'est à cette distance que
            // tombe l'axe des boutons système. Le guide `.bar(onEdge:extent:)` d'iOS 27.1 a été
            // essayé : il colle la barre au bord et s'arrête 110 pt au-dessus du bas.
            let margin = PTCardTabBar.columnMargin
            let bottom = customTabBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                                                              constant: -(bottomSpacing + columnBottomInset))
            columnBottomConstraint = bottom
            columnConstraints = [
                edge == .leading
                    ? customTabBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin)
                    : customTabBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
                bottom,
            ]
        }
        NSLayoutConstraint.activate(edge == nil ? bottomConstraints : columnConstraints)
        additionalSafeAreaInsets = reservedInsets
    }
    
    override open func viewDidLoad() {
        super.viewDidLoad()
        
        self.additionalSafeAreaInsets = reservedInsets
        
        // iPadOS 18 a introduit un sélecteur d'onglets natif — une pilule centrée dans la barre de
        // navigation — qui double la barre « carte » de ce pod. On le masque par l'API dédiée.
        //
        // La version précédente forçait `traitOverrides.horizontalSizeClass = .compact` sur iPad,
        // ce qui obtenait le même effet de bord mais imposait la classe compacte à **toute** la
        // hiérarchie enfant. Mesuré en A/B sur DateLimite (iPad Air 13" / iOS 27) : rendu identique
        // avec l'une ou l'autre, donc le forçage ne payait rien de plus qu'il ne coûtait.
        //
        // `isTabBarHidden` n'était atteignable qu'une fois cessée la surcharge de
        // `setTabBarHidden(_:animated:)`, qui le détournait vers l'opacité de la barre custom.
        if #available(iOS 18.0, *) {
            isTabBarHidden = true
        }
        
        NotificationCenter.default.addObserver(self, selector: #selector(setBadge), name: .PTCardTabBarBadgeNotification, object: nil)
        
        self.tabBar.isHidden = true
        
        addAnotherSmallView()
        setupTabBar()
        
        // UITabBarController charge sa vue dès l'init, donc ce viewDidLoad s'exécute avant que
        // l'appelant ait pu poser `viewControllers` : `tabBar.items` est alors nil, et le forçage
        // faisait planter tout PTCardTabBarController() construit par code.
        customTabBar.items = tabBar.items ?? []
        // notifyDelegate: false — le contrôleur connaît déjà son index. Notifier ici relançait
        // cardTabBar(_:didSelectItemAt:), donc un popToRootViewController animé en plein viewDidLoad.
        customTabBar.select(at: selectedIndex, notifyDelegate: false)
        
        updateTabBarPlacement()
        if #available(iOS 27.1, *) {
            registerForTraitChanges(UITraitCollection.systemTraitsAffectingVerticalBarEdge) { (controller: PTCardTabBarController, _) in
                controller.updateTabBarPlacement()
            }
        }
    }
    
    /// Masque ou réaffiche la barre en ajustant aussi `additionalSafeAreaInsets`, donc en
    /// redimensionnant les vues enfants — contrairement à `hideTabBar()` / `showTabBar()`, qui ne
    /// jouent que sur l'opacité.
    ///
    /// Anciennement `setTabBarHidden(_:animated:)`, ce qui **surchargeait** la méthode UIKit du
    /// même nom (`UITabBarController`, iOS 18+) sans appeler `super` : régler `isTabBarHidden`
    /// passait par ici et ne masquait donc pas la barre native.
    open func setCardTabBarHidden(_ isHidden: Bool, animated: Bool) {
        let block = {
            self.customTabBar.alpha = isHidden ? 0 : 1
            self.isCardTabBarRemoved = isHidden
            self.additionalSafeAreaInsets = self.reservedInsets
        }
        
        if animated {
            UIView.animate(withDuration: 0.25, animations: block)
        } else {
            block()
        }
    }
    
    fileprivate func addAnotherSmallView(){
        self.view.addSubview(smallBottomView)
        
        smallBottomView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor).isActive = true
        
        let cr: NSLayoutConstraint
        
        if #available(iOS 11.0, *) {
            cr = smallBottomView.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.bottomAnchor, constant: tabBarHeight)
        } else {
            cr = smallBottomView.topAnchor.constraint(equalTo: self.view.layoutMarginsGuide.bottomAnchor, constant: tabBarHeight)
        }
        
        cr.priority = .defaultHigh
        cr.isActive = true
        smallBottomViewTopConstraint = cr
        
        smallBottomView.leadingAnchor.constraint(equalTo: view.leadingAnchor).isActive = true
        smallBottomView.centerXAnchor.constraint(equalTo: view.centerXAnchor).isActive = true
    }
    
    fileprivate func setupTabBar() {
        customTabBar.delegate = self
        self.view.addSubview(customTabBar)
        
        let height = customTabBar.heightAnchor.constraint(equalToConstant: tabBarHeight)
        heightConstraint = height
        
        // On ancre sur la barre, pas sur SON safeAreaLayoutGuide : celui-ci se déduit de la
        // position de la barre, qui dépend de cette contrainte — une dépendance circulaire que le
        // moteur ne résout qu'en multipliant les passes de layout. La barre ne touchant aucun bord
        // d'écran, ses insets sont nuls et le résultat géométrique est identique.
        leadingConstraint = customTabBar.leadingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.leadingAnchor, constant: leftSpacing)
        trailingConstraint = customTabBar.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor, constant: -rightSpacing)
        
        bottomConstraints = [
            customTabBar.bottomAnchor.constraint(equalTo: smallBottomView.topAnchor),
            height, leadingConstraint, trailingConstraint,
        ]
        NSLayoutConstraint.activate(bottomConstraints)
        
        self.view.bringSubviewToFront(customTabBar)
        self.view.bringSubviewToFront(smallBottomView)
        
        customTabBar.glassMode = glassMode
        customTabBar.tintColor = tintColor
    }
    
    @objc open func redrawCustomTabBar(animated: Bool) {
        // Les contraintes sont posées par setupTabBar(), donc depuis viewDidLoad : appelé avant
        // chargement de la vue, ce qui suit déréférencerait deux optionnels nuls.
        guard isViewLoaded, leadingConstraint != nil, trailingConstraint != nil else { return }
        
        // On solde le layout en attente HORS du bloc : sinon l'animation embarque tout ce qui
        // traînait d'invalidé dans la hiérarchie, contrôleurs enfants compris, au lieu du seul
        // déplacement de la barre. Le layoutIfNeeded du bloc doit rester sur self.view : c'est
        // l'ancêtre commun sur lequel les deux contraintes sont installées.
        view.layoutIfNeeded()
        
        leadingConstraint.constant = leftSpacing
        trailingConstraint.constant = -rightSpacing
        
        guard animated else {
            view.layoutIfNeeded()
            return
        }
        
        UIView.animate(withDuration: 0.25) {
            self.view.layoutIfNeeded()
        }
    }
    
    @objc fileprivate func setBadge(_ notification: Notification) {
        if  let index = notification.userInfo?["index"] as? Int,
            let value = notification.userInfo?["value"] as? Int {
            customTabBar.setBadge(value: value, at: index)
        }
    }
    
    /// Déclarée dans le corps de la classe, et non dans une extension : une conformité portée par
    /// une extension ne peut pas être surchargée, ce qui privait les sous-classes de tout point
    /// d'entrée pour intercepter la sélection — cas classique d'un onglet central qui doit
    /// présenter une modale au lieu de changer d'onglet.
    open func cardTabBar(_ sender: PTCardTabBar, didSelectItemAt index: Int, button: PTBarButton) {
        if selectedIndex == index,
           let navigation = selectedViewController as? UINavigationController {
            navigation.popToRootViewController(animated: true)
        }
        selectedIndex = index
    }
}

public extension Notification.Name {
    static let PTCardTabBarBadgeNotification = Notification.Name("PTCardTabBarBadgeNotification")
}
