# Ragdoll

Un corps, la gravité, et de quoi tomber. Jeu de physique 3D pour Steam Deck et Android.

## Télécharger

- **Android** : [Ragdoll.apk](../../releases/latest/download/Ragdoll.apk)
- **Steam Deck** : [Ragdoll-SteamDeck.AppImage](../../releases/latest/download/Ragdoll-SteamDeck.AppImage)

Steam Deck, en mode Bureau : clic droit sur le fichier → Propriétés → Permissions → « Est exécutable », puis clic droit → « Ajouter à Steam ». La manette marche quand le jeu est lancé depuis Steam.

## Maps

- **Entrepôt** : meubles, escalier, mezzanine, vitre
- **Immeuble** : le toit, à 33 mètres
- **Combat** : un ring dans une cour, avec un adversaire
- **Parachute** : saut d'un avion à 1 100 mètres. Ouvert trop bas ou en vrille, il ne te sauve pas
- **Crash-test** : canon, catapulte, marteau, trampolines, voiture

## Commandes

| Action | Steam Deck | Clavier |
|---|---|---|
| Marcher / caméra | Sticks | ZQSD / souris |
| Courir | R2 | Maj |
| Tomber | X | F |
| Trébucher | Y | G |
| Se relever, utiliser, ouvrir le parachute | A | Espace |
| Poings, tirer | R1 | Clic gauche |
| Pied | B | A |
| Attraper, lancer | R3 | E |
| Viser | L2 | Clic droit |
| Ralenti (choisir la zone à frapper) | L1 | R |
| Menu d'objets | Croix haut | Tab |
| Soigner | Croix bas | H |
| Retour au départ | Select | Retour arrière |
| Menu (adversaire, réglages) | Start | Échap |

## Contenu

- `game/` : projet Godot 4.5.1 (moteur physique Jolt)
- `blender/` : scripts Blender qui fabriquent le personnage, les objets cassés et les décors
- `outils/construire.sh` : fabrication de l'APK et de l'AppImage
- Bancs d'essai : `godot --headless --path game --fixed-fps 120 -- --test chutes`

## Crédits

Tout est libre d'utilisation. Personnage : [MakeHuman](https://static.makehumancommunity.org) (CC0). Meubles, façades, textures, ciel : [Poly Haven](https://polyhaven.com) (CC0). Mouvements : [CMU Graphics Lab](http://mocap.cs.cmu.edu), financé par la NSF EIA-0196217. Sons : freesound.org (CC0), liste dans `SONS.md`. Police : Barlow Condensed (OFL).
