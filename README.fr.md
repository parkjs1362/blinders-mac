<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Icône Blinders">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>Seule la fenêtre utilisée reste claire.</b><br>
  Une petite app Mac pour rester concentré. La fenêtre de devant reste claire. Le reste s'assombrit.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 ou plus récent">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="version 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="licence MIT">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="environ 1 Mo">
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <b>Français</b>
</p>

<p align="center">
  <img src="docs/images/settings-fr.png" width="640" alt="Réglages de Blinders">
</p>

## Pourquoi

Comme les œillères d'un cheval de course : la fenêtre utilisée reste claire, et le reste du bureau se tait. Les autres fenêtres et le bureau sont toujours là. Ils sont seulement assombris. Pas de compte, pas de télémétrie.

## Fonctions

- **Assombrissement du focus.** La fenêtre de devant reste claire. Les autres fenêtres et le bureau s'assombrissent sur chaque écran. L'ombre ne prend pas les clics.
- **La barre des menus et le Dock restent clairs.** L'ombre est au niveau d'une fenêtre normale, donc la barre des menus et le Dock restent au-dessus.
- **Obscurité** de 10 % à 90 %. La valeur de départ est 50 %. Au lancement suivant, une valeur enregistrée est arrondie vers le bas au multiple de 10.
- **Pause** de 10 minutes ou 1 heure. L'indication arrondit le temps restant à la minute supérieure, et affiche au moins 1 minute. Quitter l'oublie. **Reprendre** l'arrête plus tôt.
- **Ouverture à la connexion,** une fois l'app placée dans `/Applications`. L'app ne vérifie pas ce dossier. Si macOS refuse l'élément de connexion, la page App affiche l'erreur.
- **Barre des menus et Dock.** Chacun peut être affiché ou masqué. L'un des deux reste visible. Si les deux étaient enregistrés comme masqués, les deux reviennent.
- **Un clic sur le bureau** retire l'ombre. C'est le Finder sans fenêtre. Une fenêtre du Finder reste claire comme les autres. Choisir une fenêtre ramène l'ombre.
- **Si une app de devant autre que le Finder n'a pas de fenêtre,** chaque écran s'assombrit, pour ne pas prendre une app en arrière-plan pour celle qui est utilisée.
- **Grande fenêtre de devant.** Si elle couvre plus de 90 % de la surface d'un écran, cet écran reste clair. Les autres restent assombris. Si deux écrans conviennent, seul le premier que Blinders voit reste clair.
- **Accessibilité.** Pas d'assombrissement tant que Blinders n'est pas autorisé. L'enregistrement de l'écran n'est pas utilisé. S'il est désactivé au lancement, les Réglages s'ouvrent.
- **Une seule copie lancée.** Ouvrir Blinders à nouveau affiche les Réglages de la copie déjà lancée.

## Télécharger

1. Téléchargez `Blinders-0.1.2.zip` depuis [Releases](../../releases).
2. Décompressez et placez `Blinders.app` dans `/Applications`.
3. Cliquez l'app avec le bouton droit et choisissez **Ouvrir**, puis **Ouvrir** encore. Elle n'est pas encore notarisée, donc le premier lancement demande ce clic en plus.
4. Ouvrez **Réglages Système → Confidentialité et sécurité → Accessibilité** et activez Blinders. Si l'interrupteur est déjà activé et que rien ne s'assombrit, désactivez-le puis réactivez-le.

L'icône du Dock est une fenêtre coupée en une moitié claire et une moitié sombre. Cliquez l'icône du Dock, ou le **B** de la barre des menus, pour ouvrir les réglages.

## Compiler

Swift tools 5.9 et macOS 14 ou plus récent.

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh` fait une compilation release, assemble `build/Blinders.app` avec `Info.plist` et `Resources/AppIcon.icns`, et le signe ad hoc comme `com.joonit.blinders`. Le script ne lit aucune variable d'environnement.

Une nouvelle compilation change la signature. Il faut alors désactiver puis réactiver Accessibilité.

```bash
swift test
swift run Blinders --self-check
```

`swift test` vérifie les règles d'assombrissement sans ouvrir de fenêtre. `--self-check` vérifie comment une app de devant devient une ombre, puis quitte. Il ne demande pas Accessibilité.

Plan des sources : [docs/structure.md](docs/structure.md).

## Licence

[MIT](LICENSE) © 2026 Joonit
