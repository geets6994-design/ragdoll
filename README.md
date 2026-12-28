# Ragdoll

Un corps, la gravité, et de quoi tomber. Jeu de physique 3D pour Steam Deck.

## Télécharger

- **Steam Deck** : [Ragdoll-SteamDeck.AppImage](../../releases/latest/download/Ragdoll-SteamDeck.AppImage)

La version Android s'arrête à la [0.2](../../releases/tag/v0.2).

Steam Deck, en mode Bureau : clic droit sur le fichier → Propriétés → Permissions → « Est exécutable », puis clic droit → « Ajouter à Steam ». La manette marche quand le jeu est lancé depuis Steam.

## Maps

- **Entrepôt** : meubles, escalier, mezzanine, vitre
- **Immeuble** : le toit, à 33 mètres
- **Falaise** : deux planches à 12 mètres au-dessus de la mer, bateaux et jetée
- **Piscine** : grand bain, plongeoirs à 4 et 7,7 mètres
- **Usine** : une friche, une passerelle, un sac de frappe
- **Rue de nuit** : la pluie, une ruelle, et des voitures qui passent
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
| Sauter, se relever, utiliser, ouvrir le parachute | A | Espace |
| Nager | Stick gauche | ZQSD |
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
- `outils/construire.sh` : fabrication de l'AppImage
- Bancs d'essai : `godot --headless --path game --fixed-fps 120 -- --test chutes`

## Crédits

Personnage : [MakeHuman](https://static.makehumancommunity.org) (CC0). Meubles, façades, textures, ciel : [Poly Haven](https://polyhaven.com) (CC0). Mouvements : [CMU Graphics Lab](http://mocap.cs.cmu.edu), financé par la NSF EIA-0196217. Sons : freesound.org (CC0), liste dans `SONS.md`. Police : Barlow Condensed (OFL).

### Modèles 3D sous licence CC-BY 4.0

Allégés et modifiés pour le jeu (textes effacés, parties mobiles séparées).

| Modèle | Auteur |
|---|---|
| [Antonov An 12](https://sketchfab.com/3d-models/707e22f6edc64871b8c02f556be03075) | helijah |
| [1992 Smaland 150 Sedan](https://sketchfab.com/3d-models/000b76f2b03e44e8ab44e1a1614be0f4) | Andrew Duong |
| [2001 Crown Victoria Taxi Game Prop](https://sketchfab.com/3d-models/2429a825ff1646568e8e6e1453f9c501) | 8sianDude |
| [wrecked sedan](https://sketchfab.com/3d-models/6f77e57d10134cbba2c8ba06eefd1ed1) | PorscheAaron |
| [Catapult](https://sketchfab.com/3d-models/7e220a92e1064da797e80d43a1cdc349) | ArchViz |
| [Victorian Row Boat](https://sketchfab.com/3d-models/3e9093b6f0ce474da4d8cfea7e01f420) | Ashley Aslett |
| [Fisher boat](https://sketchfab.com/3d-models/385b039e95754dca8d8c045ed0c515cf) | Batuhan13 |
| [Forklift Truck](https://sketchfab.com/3d-models/060f3f8bc7de4e6ca2f348d414702e9d) | louis-muir |
| [Vintage / Old punching bag](https://sketchfab.com/3d-models/487e01cd3eea41c8a49062956c79eb66) | maxsbond.work |
| [Fire Escape](https://sketchfab.com/3d-models/8b33ab96b91a45b1bdaa81b3effd7970) | KnightFallows |
| [Game Ready Japanese Small Vertical Neon Sign](https://sketchfab.com/3d-models/5849c107ecb7472bb1eef028f5b97f0d) | Alex Bes |
| [Abandoned Warehouse - Interior Scene](https://sketchfab.com/3d-models/1d5285f2e0fd4211a27c8042496d5959) | Aurélien Martel |
| [Azure Swimming Pool Pripyat](https://sketchfab.com/3d-models/0ff412bf322b4e1db0c97a4ebae17e62) | Ya |
