# REPAIN — étude de faisabilité : mode « Free Roam » (marcher dans les niveaux) et caméra libre / mode photo

*27 nov. 2026 — étude en lecture seule : le jeu n'a pas été lancé, rien n'a été compilé, aucun fichier du dépôt modifié.
Seul ce rapport a été écrit. Les petits scripts d'analyse (décompression des `.chl`, désassemblage capstone de
l'EBOOT, références de chaînes) sont restés dans le scratchpad de la session, hors dépôt ; leurs résultats sont cités ici.*

Conventions : « **vérifié** » = lu dans les données ou le code ; « **hypothèse** » = déduit, à confirmer. Les adresses
`0x…` du code sont des **adresses virtuelles** de l'EBOOT 07.60 (celles des `func_XXXXXXXX` du code relevé). Attention : les
adresses de chaînes citées dans la demande (« vers 0x5e5970 ») sont des **offsets de fichier** ; l'adresse virtuelle est
`offset + 0x10000` (`HavokDebugMode=` est en VA 0x5f5970). TOC (r2) = `0x7492A8`.

---

## 0. Réponse courte

* **Oui, c'est faisable, mais par étages, et pas au même prix :**
  1. **Caméra libre / mode photo : bon rapport effort/résultat** (≈ 2–3 sessions pour un mode photo propre), en grande partie
     côté backend D3D12 qui a déjà tout ce qu'il faut (matrices caméra identifiées, historique d'images, mode « debug zoom »
     en espace clip). Il existe en plus **une caméra libre native dans le jeu (replay : `LockedCam` / `FreeCam`,
     `ReplayCamCollisions=`)** qu'il faut d'abord tester : c'est la première chose à faire quand la machine est libre.
  2. **Marcher à pied : faisable en prototype (≈ 4–6 sessions), pas gratuit.** Les briques existent : les personnages jouables
     **partagent exactement leur squelette avec leur variante PNJ** (os identiques, même ordre — vérifié sur 4 paires dont Jarvis) et
     les variantes PNJ contiennent les cycles de marche / course / repos ; l'API de script du moteur contient `PlaceObjectAt`,
     `SetObjectAngle`, `SetCharacterAnimation`, `GetCharacterAnimationState`, `IsCharacterAnimStateDone`, `SetLookAtObject`,
     `EnableCharacterCollisionDetection` qui marchent sur des *personnages*. Ce qui manque est le **contrôleur de
     locomotion des PNJ** (code C++ du moteur, sans données de comportement à réutiliser : pas de graphe Havok Behavior dans les
     fichiers) et la **caméra à la troisième personne**.
  3. **Contrôleur entièrement sur mesure : à éviter** (≥ 8–15 sessions, gros risques, pas de gain par rapport à 2).
* **Recommandation (détail §5)** : (a) tester le replay natif `FreeCam` ; (b) construire le mode photo côté backend
  (substitution de la matrice vue-projection + désactivation du culling pendant la pause) ; (c) seulement après, si l'envie est
  là, un prototype « marcheur » piloté par script dans un niveau FreePlay, en pilotant un PNJ existant.

---

## 1. Ce qui existe (preuves)

### 1.1 Squelettes et animations des personnages

Les `.chl` des personnages sont des paquets Havok 4.6 enveloppés dans un conteneur `segs` : en-tête `segs`, version 4,
nombre de segments (u16), taille décompressée, taille compressée, CRC, offset de départ + 1, table de 8 octets par segment
(la 2ᵉ moitié = offset du segment suivant + 1), puis des flux **deflate bruts** de 64 Kio décompressés. Une fois décompressés on
lit les noms d'os (`hkSkeleton`), les noms de clips et la liste de types Havok.

* **Chaque personnage a deux fichiers.** Le jouable (ex. `Jarvis\Jarvis_PS3Data\Jarvis.chl`) ne contient que des **poses de vol** :
  `SpreadEagle`, `Cannonball`, `Superman`, `FeetFirst`, `AltPose1-4`, `HurtPose*`, `GrabLeft/Right/Above/Below`, `FaceAction1-3`, `ArmsOut`… —
  **aucun cycle de marche**. La variante `*_NPC` (ex. `Jarvis_NPC\Jarvis_NPC_PS3Data\Jarvis_NPC.chl`) contient la liste d'états d'animation
  standard et les clips de locomotion.
* **Même squelette (vérifié : même ensemble d'os et même ordre)** pour les paires :

  | Jouable | Variante PNJ | Os | Clips de locomotion/repos dans la variante PNJ |
  |---|---|---|---|
  | Jarvis | Jarvis_NPC | 51 (chaînes d'os relevées) | `NPC_Flee`, `NPC_Idle`, `NPC_Line_Dance`, `Levitation` |
  | Asian_School_Girl | Asian_School_Girl_NPC | 55 | `NPC_Flee`, `NPC_Idle`, `NPC_LineDance` |
  | Santa | Santa_NPC | 45 | `NPC_Flee`, `NPC_Idle` |
  | Punker | Punker_NPC | 55 | `SoreSpot_Walkcycle`, `SoreSpot_Flee`, `SoreSpot_Idle`, `NPC_Line_Dance` |

  Même constat par empreinte des os pour Hoochie_Momma, Dwarf_Pirate, Dwarf_Ninja, Kenneth (+ Kenneth_Bunny), Cow_Mascot_2 / Cow_Mascot_2_Launch /
  Ed_Xmas (3 personnages sur le même squelette). **Donc : les clips d'une variante PNJ peuvent piloter le personnage jouable correspondant.**
* **Les PNJ « génériques » (mamies, mimes, etc.) ont de vrais cycles de marche.** Clips relevés : `Granny_2` : `Granny_Walkcycle`,
  `Granny_Fleecycle`, `Granny_Idle`, `Granny_Look_Around_Idle`… ; `Mime_2` : `Walk`, `Run`, `Run_Stop`, `Walk_In_Place`, `Idle_1`… ;
  `Generic_Adult_Male` : `Walkcycle`, `GAM_Fleecycle`, `Idle`, `Looking_Around`… ; plus Cheerleader_NPC, Mummy, Gladiator, Alien, Stilts_Guy,
  Tiki_Midget, Dino_Mascot, Mascot_Pirate, etc. Ces squelettes (37–125 os) sont **différents** de ceux des personnages jouables.
* **Table d'états commune** (présente dans tous les `*_NPC` / PNJ, dans cet ordre, sous forme d'énumération `hkxSparselyAnimatedEnum`) :
  `MoveLoop`, `MoveFastLoop`, `StopFast`, `HurtPoseGeneric/Head/Groin`, `Action1..8`, `Reaction1..8`, `DodgeJump/Duck/Left/Right`,
  `FaceAction1..3`, `SitInCar`, `BasicIdle`, puis les noms de clips propres au personnage. **Ces noms ne sont pas dans l'EBOOT** : le moteur
  adresse les animations par indice (`SetCharacterAnimation(characterIndex, …)`), le nom n'est que de la métadonnée. Hypothèse raisonnable :
  `MoveLoop` = marche, `MoveFastLoop` = course (`*_Walkcycle` / `*_Fleecycle`), `BasicIdle` = repos.
* **Le moteur n'utilise pas de graphes Havok Behavior.** Les classes `hkbStateMachine`, `hkbGetUpModifier`, `hkbPoweredRagdollModifier`,
  `hkbPoseMatchingModifier`… sont présentes dans l'EBOOT (SDK Havok lié entier), mais **aucune donnée de comportement** n'a été trouvée dans les
  fichiers décompressés (personnages, `levelData`, `staticData`). La locomotion, la fuite (« Will start fleeing ») et le relèvement sont donc
  du **code C++ propre à PAIN** (Idol Minds), pas des données réutilisables.
* **Chaînes de l'EBOOT utiles** : `ragdoll_*` (20 os de la ragdoll), `NPC EYES`, `Head_Top` / `Face_LEye` / `Face_REye` (suivi du regard),
  `hkSND_NPC_` / `hkNORAG_NPC_` (groupes de collision PNJ), `CPhantomNPCAction` + `CPhantomNPCCallbackShape` (zone de réaction des PNJ),
  `CCharacterProxyListener` / `hkCharacterProxyCinfo` (**contrôleur de personnage Havok à capsule** : c'est ainsi que les PNJ marchent au sol),
  `SetNPCDangerAngle`, `SetNPCReactViewAngle`, `SetCharacterCollisionQuality` (« Only works with NPCs! »).

### 1.2 Le joueur dans le moteur : `CPlayer`, `CPlayerHuman`, `CPlayerNPC`

RTTI de l'EBOOT (vtables : `CPlayer` 0x702248, `CPlayerHuman` 0x702330, `CPlayerNPC` 0x702438, 51 méthodes virtuelles chacune) :

* `CPlayerHuman` et `CPlayerNPC` **dérivent de `CPlayer`**. Aux emplacements virtuels, `CPlayerHuman` surcharge ~14 méthodes (entrées pad, lancer :
  0x4b8d8, 0x4a44c, 0x4bc38, 0x4a368, 0x4a390, 0x4a340, 0x49db4, 0x4da9c, 0x4b984, 0x4b748, 0x4fd14, 0x4b154, 0x4b25c) ; `CPlayerNPC` n'en surcharge que 5
  (destructeurs, 0x53a98, 0x4a170, et `0x545c4` qui boucle sur ses « cull objects » de 0x160 octets).
* Les messages d'erreur de l'API de script parlent de « Player », « Character » et « GameObject » comme de trois familles d'objets ;
  `SetNPCDangerAngle: Doesn't work with the player character` indique que le **joueur et les PNJ sont des « personnages » du même type**,
  distingués par un indicateur. (Interprétation : à confirmer en lisant `0x6c6cc` / `0x6dd84`.)
* **Hypothèse** : un « joueur marcheur » serait une sous-classe de `CPlayer` hybride (entrées de `CPlayerHuman` + corps de `CPlayerNPC`).
  Le code de `CPlayerNPC` visible est mince ; la vraie locomotion est ailleurs (non localisée).

### 1.3 Les scripts de niveau (`port\prx760\`, 159 modules)

* Un script = un `LevelScript.sprx` par niveau, chargé par `port\pain_prx.cpp`. Il **exporte 12 NID** (points d'entrée : init, update,
  fin…, mêmes NID pour tous) et **n'importe que de la libc** (10 NID). Toute l'interaction avec le moteur passe donc par une **interface C++ virtuelle**
  (`CScriptingInterface`, vtable 0x706480, ≥ 208 emplacements ; implémentation `CScriptingImplementation`, vtable 0x706970, 401 emplacements ;
  `CScriptingInterface1_7`…`4_03` = versions d'ABI) dont le pointeur est donné au script.
* **Les scripts ne créent aucun personnage.** Leurs chaînes ne contiennent que des règles de jeu : classes `GeneralScriptParentClass`,
  `LaunchCounter`, `ForceRelaunch`, `TimeModifier`, `ShotClock`, `TutorialScripts`, `CharacterUnlock_*`, `StatTracking_*`, `PSNTrophy_*`,
  `OnlineRanking`, `TargetIndicator`, `ThrowCrate`… Le joueur, le lance-pierre (`CRubberBand`), les PNJ sont créés par le **moteur** à partir de
  `levelData.chl` / `Solution.chl` (manifeste d'assets) et des clés d'autorun (`Character=`, `Theme=`, `Challenge=`, `Solution=`).
  Les lanceurs sont des classes moteur : `CRubberBand` (lance-pierre), `CCannon`, `CPunch`, `CRhino`, `COppressor`, `CMoveLauncher`.
* **API de script identifiée** (messages d'erreur ↔ fonctions ; plage de code 0x6b000–0x89000, voir §6) — celles qui comptent pour nous :
  `SetCharacterAnimation`, `GetCharacterAnimationState`, `IsCharacterAnimStateDone`, `IsCharacterInRagdoll`, `ActivateCharacterFromLastHavokUpdate`,
  `EnableCharacterCollisionDetection`, `SetCharacterCollisionQuality`, `PlaceObjectAt` (accepte un *Character*), `PlaceObjectAtPosWithRotation`
  (objets seulement), `SetObjectAngle` (accepte Player/Character, pas les objets), `SetObjectLive`, `SetLookAtObject`, `GetObjectPosition`,
  `GetObjectVelocity`, `OochObject` / `OochObjectVertically` (la seule « commande » du joueur en vol : pousser le corps pendant le vol),
  `SetLauncherAngle`, `SetLauncherTrajectory`, `PlaceObjectInfrontOfLauncher`, `FlopMoCo` / `HasOochedGesturedWithMoco` (PS Move).
  Limites : `GetObjectMatrix` / `SetObjectMatrix` **ne marchent pas sur les personnages** ; **aucune lecture de stick** n'apparaît (juste des
  vibrations ; le pad est géré par `JPadsClass` côté moteur) ; **aucun lancer de rayon / test de sol** n'apparaît.
* Le niveau « FreePlay » (`Downtown__SinglePlayer__FreePlay`, `FreePlay2..4`, `Gym__…`, `MovieLot__…`, `Axe__…`, etc.) est l'hôte naturel d'un
  mode sans but : ses scripts ne font que du suivi (stats, trophées, déblocages).

### 1.4 Debug / dev

* `RunConfig.txt` / `Config.txt` / `autorun.txt` sont lus par la fonction **0x171F8** (VA). Clés vérifiées : `HavokDebugMode=` (`None`, `VDB`, `Timings`,
  `SnapShot`, `VDBServer` — Havok Visual Debugger, pas une caméra), `ExperimentalSounds=`, `PrintSoundPlays=`, `Scripts=` (`Debug` | `Release` : choisit
  `PS3_PPU_Debug/LevelScript.ppu.sprx` ou `PS3_PPU_Release/LevelScript.sprx` ; **aucun dossier `PS3_PPU_Debug` n'est livré**), `EnableAdServer`, `EnableNP`,
  `ReplayCamCollisions=` (On/Off). L'autorun lit `Challenge=`, `Solution=`, `Character=`, `Character2=`, `Theme=`, `ThemeIcons=`, `ThemeAudio=`,
  `BaseChallenge=`, `ChallengeName=`, `3DEnable=`.
* **Pas de caméra libre de debug, pas de mode sandbox, pas de menu de triche de dev** trouvés. Il y a `DebugSelection` / `DebugMenu` /
  `CheatEnabled` / `/cheat.cfg` / `Cheat: ` / `Unlock: ` mais c'est le système de **codes de déblocage** du jeu, sans rapport avec le déplacement.
* **Caméra de replay pilotable : OUI, native.** Éléments vérifiés :
  * classes `CReplaySystem` (vtable 0x709dc0), `CPainReplay` (0x707238), `CPainReplayEditor` (0x7072e8) ; l'éditeur de replay place des caméras
    (`ReplayEditPlaceCamera`, `ReplayEditPlacingCamera`, `EditCamera`, `BarCamera`, vitesse `BarSpeed2x/4x/OneHalf/OneQuarter`) ;
  * variables d'interface `ReplayControlsAvailable`, `ReplayFreeCamAvailable` ; sprites `LockedCam` / `FreeCam` avec animations
    `FreeCamInAnimation` / `FreeCamOutAnimation` ; la fonction UI **0xC10E4** bascule entre les deux selon une variable de `theGameVars` (0x8C6280 +0x3C8,
    0 = verrouillée, 1 = libre — *hypothèse sur le sens exact*) ;
  * la caméra du jeu (`GameCamera.cpp`, constructeur **0x21180**, mise à jour **0x25488**) possède trois corps physiques Havok : `CameraAnchor`,
    `CameraBody` et **`ReplayCameraBody`** ; `ReplayCamCollisions=` règle leurs collisions ; messages réseau `SnapCameraMessage`,
    `GameCamera::NETWORK_CONTROL` ;
  * `replaySlowMo`, `replayStandard`, `TimeModifier` (script) : le ralenti existe.
  * **Non vérifié :** que le replay (sauvegarde `.hdr/.dat`, UI, caméra libre aux sticks) fonctionne sur le port. Rien dans `NOTES.md` ne mentionne l'avoir essayé.

### 1.5 Rendu (backend D3D12)

`ps3recomp\libs\video\rsx_d3d12_backend.c` (11 277 lignes) a déjà, pour l'interpolation 60 FPS :

* les matrices de la scène **par draw**, identifiées (NOTES « 60 FPS image quality ») : **c0..c3 = vue-projection de la caméra**, **c100..c103 = MVP de l'objet**, **c104..c107 =
  matrice monde** (identité pour ~65 % des draws), c108..c111 = matrice lumière/ombres, c112 = brouillard, **c113 = position caméra** ; le décor
  passe par c100..c103 *seuls* dans les premières passes (leurs c0..c3 sont ceux de l'image précédente), d'où le vote `fi_cam_note` / `fi_prepare`
  (caméra = MVP la plus fréquente des draws à monde identité) ; `fi_reproj` calcule `A·B⁻¹` en double ;
* **un « debug zoom » en espace clip** (`DBG_ZOOM` / `DBG_CENTER` / `DBG_LOCK`, l. 4052-4073), appliqué par l'épilogue du vertex shader
  (`pos.xyz = p.xyz * vp_posscale + p.w * vp_posoffset`) : zoom + recentrage seulement, **ni rotation ni translation 3D** ;
* un historique de 3 images (profondeur + couleur) et une file de présentation ; l'overlay F1/F2 (clavier géré dans la procédure de fenêtre, l. 750).

---

## 2. Approche A — caméra libre / mode photo (classée n°1)

Trois variantes, de la moins chère à la plus complète. Elles se combinent.

### A0. Tester la caméra libre native du replay
* **Idée** : jouer un lancer, ouvrir le replay depuis le menu pause / résultats (`ReplayPopupActive`, `ReplayEditorSelected`, `SaveReplaySelected`), passer en `FreeCam`.
* **Effort** : ≈ 0,2 session (manipulation manuelle, aucun build). Peut aussi se faire en autorun puis menu.
* **Risques** : le replay peut dépendre d'un système de sauvegarde (`.hdr/.dat`, `ReplaySaveForm`) ou d'un chemin non porté ; le rendu des sticks dans le replay est un
  point d'entrée précis (cellPad) probablement déjà fonctionnel puisque la navigation de menu l'est.
* **Première étape concrète** : quand la campagne de tests est finie, lancer Downtown FreePlay, tirer Jarvis, ouvrir le menu pause et chercher « Replay / Rediffusion ».
  Si l'option existe : tester `FreeCam`, noter si la caméra bouge aux sticks et si `ReplayCamCollisions` (RunConfig) change quelque chose. Sinon : chercher le déclencheur dans
  `0x9A884` (fonction qui publie `ReplayControlsAvailable` / `ReplayFreeCamAvailable`) et `0xC10E4`.

### A1. Mode photo côté rendu (substitution de la vue-projection) — **recommandé**
* **Principe** : à l'appui d'une touche (ex. F3), figer la logique (pause du jeu) et, pour chaque draw de la scène, remplacer la caméra :
  `MVP' = VP'·VP⁻¹·MVP` (même algèbre que `fi_reproj`), `VP'` étant pilotée par un contrôleur 6 axes (clavier/souris/stick droit) ; mettre à jour c113 (position caméra,
  utilisée par brouillard/spéculaire) et le skybox. Les éléments par-draw existent déjà (`mv_w`, `mv_csig`, fi_cam_note) ; le chemin « constantes par draw » est
  l.4040-4095 (là où `DBG_ZOOM` modifie déjà la projection).
* **Effort** : ≈ 2 sessions pour un mode photo correct (pause + déplacement + FOV + masquage du HUD + capture). ≈ +1–2 sessions pour supprimer les trous de culling (voir ci-dessous).
* **Limites (réelles)** :
  1. **Le culling se fait pour la caméra du jeu**, à deux niveaux, tous deux sur SPU : le job 203 (Edge Geometry, culling triangle : *backface + frustum*, kernel `0x10440`,
     bloc matrice S+0x1E0 = ViewportInfo, `work\JOB203_ANALYSIS.md` §4.1) **et** un job de culling d'objets (`SpuCull`, `JobCull`, `WwsCullJobList`, « too many occluders »).
     Hors du frustum d'origine, la géométrie n'est **jamais soumise** : en pivotant on voit des trous et des cadrages incomplets.
     Atténuation : le noyau natif `j203_native.c` est notre propre code — on peut y désactiver le test frustum quand le mode photo est actif (ne pas faire de backface-cull
     est inutile) ; reste à localiser et neutraliser le job `SpuCull` (même méthode : chaînes → xref → module SPU, `work\find_jobmods.py`). **Risque moyen, à valider
     par un test de rendu**, et coût GPU/SPU supérieur (on rend tout), acceptable pour un mode photo.
  2. Les ombres suivent le frustum d'origine (cascade) : stables pour de petits déplacements, fausses au loin (c108..c111 ne sont pas recalculés).
  3. Les sprites/billboards (≈ 850 par image) sont reconstruits face à la caméra du jeu : ils resteront orientés vers elle (négligeable en photo).
  4. Les LOD, les décors « lointains » et les effets plein écran (brouillard c112, flou) sont calculés pour la caméra du jeu.
  5. Pendant une pause du jeu, il faut que le moteur continue à émettre la même image (le flux est constant tant que la scène ne change pas) : vérifier que le menu pause n'arrête
     pas l'émission des draws de la scène.
* **Première étape concrète** : en s'appuyant sur `DBG_ZOOM`, ajouter un mode `PAIN_PHOTO=1` dans la fonction des constantes par draw (l. 4040) qui applique une
  matrice `VP'·VP⁻¹` fixe (rotation de 20° autour de l'axe vertical) aux draws de la passe couleur (zeta 0x1690000, rt 0x790000) et **regarder le résultat sur une capture** : cela
  mesure immédiatement l'ampleur des trous de culling avant de s'engager.

### A2. Caméra libre « côté jeu » (surcharge de `GameCamera`)
* **Principe** : au lieu de truquer le rendu, remplacer la position / cible produites par `GameCamera` (mise à jour `0x25488`, état dans l'objet : `m_lookAt`, vérifié par l'assertion `m_lookAt.x() == m_lookAt.x()`),
  de sorte que **tout** (culling SPU, LOD, ombres, streaming de sons) suive. Équivalent à ce que fait le replay natif.
* **Effort** : ≈ 1–2 sessions après A0 (si A0 marche, le plus gros du travail est de savoir comment le jeu entre en mode caméra libre).
* **Risques** : `GameCamera::Update` est une très longue fonction -O0 (~540 instructions, boucle de sous-pas) ; les appels directs entre fonctions relevées sont des appels C++ statiques — **seuls
  les appels virtuels / indirects sont interceptables à l'exécution** (`ppu_register_function` sur une adresse + patch d'un emplacement de vtable en mémoire invitée) ; pour un appel direct il faut régénérer le code relevé
  (rebuild complet ~12 min, passes `postlift.py` / `pain_natives.py`).
* **Première étape concrète** : A0, puis lire la valeur de `theGameVars+0x3C8` (0x8C6280) par un simple `PS3_TRACE`/point de lecture quand on bascule l'UI.

**Verdict A** : lancer A0 (gratuit), puis A1. A2 si A0 réussit et que le culling d'A1 s'avère trop pénible.

---

## 3. Approche B — personnage marcheur piloté par le comportement d'un PNJ (classée n°2)

* **Ce qui joue en notre faveur** (vérifié §1.1–1.3) : squelettes identiques jouable↔PNJ pour Jarvis, Asian_School_Girl, Santa, Punker et d'autres ; clips `NPC_Idle` / `NPC_Flee` (course) ou
  `*_Walkcycle` ; API de script marchant sur les personnages (`PlaceObjectAt`, `SetObjectAngle`, `SetCharacterAnimation`, `IsCharacterAnimStateDone`) ; `CCharacterProxyListener` = capsule Havok déjà en usage pour les PNJ ;
  niveaux FreePlay sans règles ; la collision de décor existe puisque les ragdolls rebondissent dessus.
* **Deux variantes**
  * **B1 — réutiliser la boucle PNJ** : prendre un PNJ existant (ou la variante `_NPC` du personnage joué) et détourner sa cible / vitesse chaque image à partir du stick. Rapide *si* la locomotion
    PNJ expose un « va vers ce point » ou une vitesse désirée ; **c'est précisément ce qu'on ne sait pas** (code C++ de PAIN, non localisé ; `CPlayerNPC` visible est mince).
  * **B2 — marionnette par script (recommandé pour le prototype)** : un « script » écrit à la main en C++ (module de niveau supplémentaire enregistré comme les 159 autres dans `pain_prx.cpp`, qui
    implémente les 12 entrées et appelle `CScriptingImplementation` par son vtable) : chaque image, il lit un stick (côté hôte, via l'état cellPad déjà fourni à l'EBOOT), calcule la nouvelle position, appelle
    `PlaceObjectAt` / `SetObjectAngle`, et choisit le clip par `SetCharacterAnimation` (`BasicIdle` / `MoveLoop` / `MoveFastLoop`), en attendant `IsCharacterAnimStateDone`.
* **Ce qui manque / risque**
  1. **Pas de test de sol ni de collision** dans l'API de script : la marionnette traverserait murs et sols. Il faut soit appeler directement une fonction Havok de l'EBOOT (`hkpWorld::castRay` /
     `hkpCharacterProxy::integrate`, présentes dans le binaire mais **non localisées** — se retrouvent par leurs chaînes d'assertion/`hkCharacterProxyCinfo`), soit déplacer la capsule du PNJ via sa vitesse (B1).
  2. **Cartographie des emplacements de vtable** : la correspondance nom ↔ emplacement est faisable (messages d'erreur → fonction → emplacement dans la vtable 0x706970 : fait pour 12 fonctions dans cette étude,
     ex. `SetCharacterAnimation` = emplacement 260 (appelant direct 0x6DD84) et 399 (variante d'ABI 0x7B730), `IsCharacterInRagdoll` = 208, `ActivateCharacterFromLastHavokUpdate` = 345, `PlaceObjectAt` = 388/397/30/222…)
     mais les doublons liés aux versions d'ABI (`CScriptingInterface1_7`…`4_03`) demandent de lire quelques appelants dans un script réel pour savoir lesquels la 07.60 utilise.
  3. **Ragdoll / état** : le personnage est créé comme un corps ragdoll lancé (`SetObjectLive`, `ActivateCharacterFromLastHavokUpdate`) ; le faire passer en « debout et animé » sans passer par
     le relèvement est un état que le jeu atteint pour les PNJ (clips `Idle`, `MoveLoop`) mais dont la transition n'est pas documentée. Il faut aussi **retirer ou neutraliser le lance-pierre** (`CRubberBand`,
     `ForceRelaunch`, `LaunchCounter`) et le HUD de visée.
  4. **Caméra à la troisième personne** : celle du jeu est faite pour suivre un corps en vol (ancre + corps physiques). Pour un marcheur il faut un mode « suivi » ; c'est le même chantier que A2.
  5. Aucune garantie que la forme des niveaux se prête à la marche (zones non fermées, ragdoll-only, murs invisibles : **non vérifié**) ; les niveaux sont conçus comme arènes de tir, sans navmesh (inutile pour un joueur).
  6. **Perf** : le niveau complet est déjà dans la vue lourde à 30 FPS (~22 M sommets en vue debout) ; marcher dans la rue ne devrait pas empirer, à confirmer.
* **Effort** : prototype « un perso qui avance, tourne et joue `MoveLoop`/`BasicIdle` sur un sol plat sans collision » ≈ 2–3 sessions ; avec collision correcte (castRay Havok) + caméra de suivi + sorties propres
  ≈ 4–6 sessions. **Incertitude élevée** sur 1 et 3.
* **Première étape concrète** (lecture seule, ~1/2 session) : cartographier complètement la vtable de script (≈ 100 noms identifiables par leurs messages d'erreur), et **localiser dans l'EBOOT la fonction qui implémente
  « SetCharacterAnimation » pour un PNJ** (0x6DD84 → appelée avec quel indice d'état ?) pour confirmer que `MoveLoop` = indice 0. Ensuite : un script FreePlay minimal « bonjour » qui appelle `SetCharacterAnimation(joueur, MoveLoop)`
  et regarde ce que le moteur fait de Jarvis posé au lance-pierre (est-ce que la pose change ? est-ce un « personnage » au sens de l'API ?).

---

## 4. Approche C — contrôleur entièrement sur mesure (classée n°3)

* **Principe** : ne rien réutiliser du comportement PNJ : un contrôleur à capsule en C++ hôte, collisions contre la scène Havok, interpolation entre clips, caméra propre ; éventuellement rendu du personnage hors du moteur.
* **Pourquoi c'est le moins bon** : le squelette/skinning/ragdoll sont déjà pilotés par le moteur (skinning sur SPU, job 203) ; remplacer la locomotion revient à réimplémenter l'échantillonnage d'animation
  (Havok `hkaSkeletalAnimation` à compression ondelettes/delta, `HK_WAVELET_COMPRESSED_ANIMATION`), le mapping squelette↔ragdoll, la physique du personnage et le rendu — soit ré-écrire une partie importante du moteur
  sans symboles. Chaque morceau apporte aussi des risques de régression sur les 30 FPS durement obtenus.
* **Effort** : ≥ 8–15 sessions. **Pas recommandé.** La version « B2 + collision propre » en est une forme raisonnable, déjà couverte par B.

---

## 5. Recommandation

**Faire A d'abord, B ensuite et seulement en prototype, ne pas faire C.**

1. **Tout de suite (gratuit, quand les tests de perf sont terminés)** : A0 — tester la caméra libre native (replay `FreeCam`) et lire la valeur 0x8C6280 + 0x3C8. Résultat attendu : savoir si l'on dispose déjà d'une caméra libre « officielle »
   avec culling correct, ce qui rendrait A1 secondaire.
2. **Mode photo (A1), ≈ 2–3 sessions** : substitution de la vue-projection dans le backend + pause + contrôles (clavier/souris/stick droit) + masquage du HUD + capture PNG ; en parallèle un test d'ampleur des trous de culling
   (première étape d'A1) qui décide si l'on investit dans la désactivation du culling (`j203_native.c` + job `SpuCull`).
3. **Marcheur (B2), 4–6 sessions, optionnel et exploratoire** : démarrer par la cartographie de la vtable de script et le script FreePlay « bonjour » ci-dessus ; **critère d'arrêt** : si `SetCharacterAnimation` ne
   fait pas jouer `MoveLoop` sur le personnage joueur sans passer par le ragdoll, ou s'il faut réécrire la caméra du jeu, s'arrêter et ne garder que le mode photo.
4. À éviter : `HavokDebugMode=VDB/VDBServer` (n'ajoute pas de caméra), un contrôleur sur mesure complet (C), et tout ce qui modifierait le code relevé commun (rebuild de 12 min + risque sur les gains de perf) sans qu'une
   étape de test ne l'ait justifié.

Remarques transversales :
* Aucun mode ne doit toucher aux sauvegardes/trophées : un mode photo n'émet pas d'événements de jeu ; un mode marche passerait par un niveau FreePlay (pas de score) et ne devrait pas toucher aux statistiques
  (`StatTracking_*` sont des scripts du niveau FreePlay : à surveiller si on y branche un personnage).
* Rien dans cette étude n'a été exécuté : tout rendu réel (trous de culling, état de Jarvis après `SetCharacterAnimation`, replay) reste à mesurer.

---

## 6. Annexe : repères pour la suite

| Sujet | Où |
|---|---|
| Lecteur de `RunConfig.txt` (HavokDebugMode, Scripts, ReplayCamCollisions…) | VA `0x171F8` |
| Constructeur `GameCamera` (CameraAnchor, CameraBody, ReplayCameraBody) | VA `0x21180` ; mise à jour `0x25488` (assertion « Crap look_at again! » l. 25BC8) |
| Bascule UI `LockedCam` ↔ `FreeCam` | VA `0xC10E4` ; variable `theGameVars` = `0x8C6280`, champ +0x3C8 |
| Publication de `ReplayControlsAvailable`/`ReplayFreeCamAvailable` | VA `0x9A884` (écrit en `0x9C394`/`0x9C3A8`) |
| Vtables : CPlayer / CPlayerHuman / CPlayerNPC | `0x702248` / `0x702330` / `0x702438` (51 entrées) |
| `CScriptingInterface` / `CScriptingImplementation` | vtables `0x706480` (≥ 208) / `0x706970` (401) |
| Impl. de quelques API de script | `SetCharacterAnimation` 0x6DD84 (slot 260) ; `IsCharacterAnimStateDone` 0x6DB20 ; `GetCharacterAnimationState` 0x6B9C4 ; `IsCharacterInRagdoll` 0x6DBD0 (slot 208) ; `SetNPCDangerAngle` 0x6C6CC ; `EnableCharacterCollisionDetection` 0x6DC9C ; `SetCharacterCollisionQuality` 0x76DA8 ; `PlaceObjectAt` 0x77640 / 0x7A6A8 / 0x83E50 ; `SetObjectAngle`/`SetObjectLive` voisins ; `OochObject` 0x7DB60 ; `ActivateCharacterFromLastHavokUpdate` 0x7C70C (slot 345) |
| Boucle des « cull objects » du joueur-PNJ | `CPlayerNPC` slot 50 = `0x545C4` |
| Caméra de scène dans le backend | `fi_cam_note` l. 5915, `fi_reproj` l. 5957, contraintes par draw l. 4040-4095 (`DBG_ZOOM`) |
| Culling SPU | `work\JOB203_ANALYSIS.md` §4.1 ; noyaux natifs `port\spu_jobs760\j203_native.c` ; chaînes `SpuCull` / `JobCull` / `WwsCullJobList` : VA `0x60DEF0` (offset fichier `0x5FDEF0`) |
| Données | `game\disc\PS3_GAME\USRDIR\Art\Characters\Models\<Perso>\<Perso>_PS3Data\<Perso>.chl` ; niveau : `Themes\<T>\Levels\SinglePlayer\<L>\scene_PS3Data\levelData.chl` ; `Solution.chl` = simple manifeste de chemins d'assets (320 octets pour Tutorial) |
| Format `.chl` | `segs`, version 4 ; u16 nb. segments ; u32 taille décompressée ; u32 taille fichier ; u32 CRC ; u32 début+1 ; table de 8 octets (u32, u32=début du segment suivant+1) ; flux deflate bruts de 64 Kio |

Non couvert par cette étude : le comportement réel du replay dans le port, le contenu de `Configurations\CharacterData\eCharacterData.bin` (chiffré, 7 Ko — probablement la liste des personnages jouables /
leurs noms internes d'autorun), la table complète des ~400 méthodes de script, la fonction de locomotion des PNJ, les niveaux « Playground » (AmusementPark/Area51/Gym/MovieLot/Museum) qui pourraient avoir
des règles plus proches d'un bac à sable, et tout niveau d'exécution (aucune mesure).


---

# ADDENDUM (27 nov., après-midi) — « réutiliser un PNJ marcheur » : ce que le code dit, et plan retenu

Demande de l'utilisateur : mode **Free Roam** = choisir un personnage, se balader dans la map, **sauter**, **activer le ragdoll à volonté**, **gagner des points** ; méthode au choix. Cette section approfondit l'approche B avec de nouvelles preuves (toujours lecture seule : le jeu n'a pas été lancé, rien compilé ; la campagne de tests de perf tournait encore : un `PainRecomp.exe` était relancé chaque minute).

## A. Nouveaux faits (vérifiés dans l'EBOOT 07.60 : désassemblage capstone + chaînes)

1. **Énumération des états d'animation** (indice passé à `PlayAnimation`). L'ordre des chaînes des `.chl` est l'ordre des indices, confirmé par les appels du moteur :
   `0 MoveLoop, 1 MoveFastLoop, 2 StopFast, 3 HurtPoseGeneric, 4 HurtPoseHead, 5 HurtPoseGroin, 6..21 Action1,Reaction1 … Action8,Reaction8, 22 DodgeJump, 23 DodgeDuck, 24 DodgeLeft, 25 DodgeRight, 26..28 FaceAction1-3, 29 SitInCar, 30 BasicIdle`.
   Preuves : l'état « blessé » `0x54384` joue 3/4/5 selon la partie touchée puis 0x1A/0x1B/0x1C (FaceAction) ; l'état « esquive » `0x58EF0` joue 0x16/0x17 (DodgeJump/DodgeDuck) ; l'état « repos » compare l'anim par défaut `+0x6D38` à 0x1D/0x1E (SitInCar/BasicIdle).
   Pour un personnage **jouable**, la table est celle des poses (SpreadEagle=0, Cannonball=1, Superman=2, FeetFirst=3, AltPose1-4, HurtPose*, GrabLeft/Right/Above/Below, FaceAction1-3, ArmsOut…) : le moteur est le même, **la table dépend du fichier `.chl` chargé**.
2. **Primitives du moteur pour un « personnage »** (côté script : index ≥ 100000 ; table des personnages via `theGameVars` (0x8C6280) +0x18, recherche `0x5D680`) :
   * `0x149BFC(char, anim, mode, 0, 0, f1, f2, f3)` = **jouer une animation** (fondu/vitesse en flottants) ; `0x148FE0(char, anim)` = l'animation existe ? ; `0x148D24(char, anim)` = l'animation est terminée ? ; `0x14888C` = arrêt/reset. État courant stocké à `char+0xBF0C`, précédent `+0xBF7C`, animation de repos `+0x6D38`.
   * `0x53954(char, float4* position)` = **déplacer le personnage** : soit pose directe (`0x50A628` matrice + `0x403C8C`), soit **mouvement keyframé Havok** : `0x155238(corps +0x140, cible, 1/dt)` (signature de `hkpKeyFrameUtility::applyHardKeyFrame`, dt = `char+0xBFF0`). Les PNJ ne marchent donc pas avec un contrôleur à capsule mais par **corps rigide keyframé** (`CCharacterProxyListener` sert ailleurs). Conséquence : **pas de collision avec le décor statique pour le déplacement** (un corps keyframé le traverse) : à nous de fournir sol/murs.
3. **Machine à états des PNJ** (`CPlayerNPC`, 6 états, lancés par `0x53C1C(char, état)` → `0x18BA54` = démarrage d'une coroutine ; état écrit à `char+0xC0A0` ; table de sauts en 0x53C58) :

   | état | coroutine | rôle (déduit) |
   |---|---|---|
   | 0 | `0x599CC` | boucle d'animation par défaut / jouée par script (`SetCharacterAnimation`) ; attend la fin du clip puis revient à l'état 1 |
   | 1 | `0x54028` | réactions : `switch(anim-6)` sur Action1..Reaction8 |
   | 2 | `0x55848` | **fuite / course** : joue `MoveFastLoop`(1) en boucle, avance par pas via `0x53954` avec chrono (c'est « Will start fleeing ») |
   | 3 | `0x58EF0` | esquive (DodgeJump/DodgeDuck) |
   | 4 | `0x56424` | grosse coroutine (≈ 1200 instr.), anim lue dans `+0xBF0C` ; non décodée |
   | 5 | `0x54384` | blessé : pose 3/4/5 puis FaceAction |

   La marche (`MoveLoop`, indice 0) n'a pas été trouvée comme état à part. D'après le code, les PNJ « qui bougent » sont des **PNJ placés par le niveau qui jouent un clip et se déplacent par pas keyframés** (fuite) ou par **animation de niveau** (`LevelAnim_PlayAnim` dans l'API de script, animations Maya de nœuds). Il n'y a **ni chemins prédéfinis lisibles, ni IA de navigation** (pas de navmesh, pas de waypoints trouvés dans `levelData.chl`).
4. **Quels PNJ, dans quels niveaux** : ils sont **placés dans `levelData.chl`** (références Maya `Assets\Characters\*.mb`, p. ex. Downtown Tutorial/FreePlay : `Worker`, `cowmascot`, `GenTeenFemale`, `Granny`, `Monkey_Hang`, `Teen_male_cafe`, `Mime`, plus des véhicules) ; les scripts de niveau n'en créent aucun. Les clips de marche par PNJ sont listés §1.1. Le choix « quel PNJ existe dans ce niveau » est donc **une donnée de niveau**, pas de script.
5. **Points d'injection côté script** : parmi les 12 exports de chaque `LevelScript.sprx`, quatre NID sont identifiés par hachage de nom : **`DLLInit` 0x4D918C6C, `DLLReset` 0x4470B346, `DLLUpdate` 0x63100756, `DLLExit` 0xAC81EFA7**. `DLLUpdate` est appelé à chaque image par le moteur : un module « FreeRoam » peut s'y brancher sans toucher au code relevé de l'EBOOT (`pain_prx.cpp` enregistre déjà les fonctions des modules).

## B. Méthode retenue : « avatar PNJ piloté par un tick hôte » (approche B2 précisée)

* **Hôte** : un niveau FreePlay existant (vérifier que scores et trophées ne gênent pas) + un tick C++ hôte branché sur `DLLUpdate` (wrapper dans `pain_prx.cpp`).
* **Avatar** : un personnage PNJ placé par le niveau (ou, mieux, la variante `_NPC` du personnage choisi, si on arrive à la faire charger : voir risques). Tick par image : lire le pad (état cellPad du port), calculer vitesse et yaw, `PlayAnimation` (0 marche / 1 course / 30 repos / 22 saut), déplacer via `0x53954`, gravité + sol par une requête Havok (à localiser : `hkpWorld::castRay` ou équivalent, présent dans le binaire).
* **Ragdoll à la demande** : passer le PNJ en état « blessé » (état 5) ou appeler l'activation ragdoll du moteur (`IsCharacterInRagdoll`, `ActivateCharacterFromLastHavokUpdate` = emplacements 208/345 de l'API de script ; chaîne « Unable to enable/disable NULL ragdoll » à localiser) ; revenir debout = `BasicIdle` + recalage du corps keyframé sur le bassin.
* **Caméra** : celle du jeu suit le corps lancé ; on attache la **caméra libre du backend** (approche A1) à l'avatar (3ᵉ personne, rotation au stick droit) pour éviter de réécrire `GameCamera`.
* **Points** : le score de PAIN est calculé par le script et le moteur pour le joueur lancé (`PainScore`, `DamageScore`, combos). Deux options : faire de l'avatar ragdoll le « Player » du moteur pendant les phases ragdoll (échange d'index), ou un score hôte simple (vitesse d'impact × objets cassés via `GetObjectVelocity` / `IsObjectBroken`). À trancher après lecture du calcul de score.

## C. Estimation révisée et risques majeurs

* **≈ 6 à 10 sessions** pour un Free Roam jouable (marche + saut + ragdoll + caméra + score simple), et seulement quand **la machine est libre** pour construire et tester (build complet ThinLTO ≈ 12 min, jeu à lancer).
* Risques, par ordre : (1) **choix du personnage** : un PNJ n'existe dans un niveau que s'il y est placé ; charger `Jarvis_NPC` etc. à volonté demande de comprendre le chargement d'assets de personnages (`CActorAssets`, `NPCLoadIDs`) ; repli : n'offrir que les PNJ du niveau, ou ajouter la référence `.chl` dans les données du niveau ; (2) **collision de décor** pour un corps keyframé ; (3) **transition ragdoll ↔ debout** ; (4) score ; (5) régressions de perf : ne pas toucher au code relevé commun.
* **Première étape concrète, quand la machine est libre (≈ 1 session)** : wrapper `DLLUpdate` qui ne fait que journaliser (liste des personnages du niveau : index, nom, anim courante `+0xBF0C`, position), puis une touche de test qui appelle `0x149BFC(char, 1)` sur un PNJ et `0x53954` avec un petit décalage, pour **voir un PNJ courir à la commande**. Si cela marche, le reste est de l'ingénierie ; sinon il faut revoir les états 0 et 4.

---

# RÉSULTATS DU PROTOTYPE (27 nov., soir) — `port\pain_freeroam.cpp`, essais en jeu (Downtown / FreePlay)

Module inactif sans `PAIN_FREEROAM=1` (aucun effet sur le jeu normal). Variables : `PAIN_FR_AUTO=1` (scénario sans clavier),
`PAIN_FR_LOG=<ticks>`, `PAIN_FR_PROBE=1` (compteurs d'appels). Lancement de test :
`work\autorun760.ps1 -Theme Downtown -Challenge FreePlay -Settle 35 -Press @(0x4000,0,0x4000,0,0x4000,0) -Cap -Env @{PAIN_FREEROAM='1';PAIN_FR_AUTO='1'}`.

## Établi (vérifié en jeu)
* `DLLUpdate` du script de niveau n'est appelé **qu'une fois** : inutilisable comme tick. **Tick par image trouvé** : `0x1031CC`
  (virtuelle vide, `blr`) appelée ~30×/s par le fil principal sur l'objet global `0x009A65D8` ; on l'enveloppe via le registre de fonctions.
* **Table des personnages** : monde `0x009C2E50`, 8 entrées (FreePlay) à `monde+0x5CAC`, pas `0xD0`, `entrée+4` = CPlayer*. Les
  adresses correspondent aux démarrages de la machine à états du moteur.
* **Marcheurs** : les PNJ en état 4 (coroutine `0x56424`, animation 0 = MoveLoop) se déplacent seuls (observés : #1 et #2) ; les PNJ en
  état 0 (animation de script) restent immobiles.
* **Position** : `CPlayer+0xBF40` (x,y,z,1.0), copie à `+0xBF80`. Corps Havok : `*(CPlayer+0x6D98)` ; `corps+0x140` = position,
  `+0x150` = quaternion, `+0x160` = échelle. Écrire ces champs directement **persiste** (le moteur ne les écrase pas).
* Le jeu peut forcer les entrées au pad (`PAD_FILE`) et passe les écrans d'astuce avec X.

## Pas résolu
* `PlayAnimation` `0x149BFC` appelée depuis le tick : retour -1/0, l'état d'animation (`+0xBF0C`) ne change pas (réécrit par la coroutine d'état ?).
* `0x53954` ne fait rien tant que `CPlayer+0xC160 == 0` ; `0x155238` (pilotage keyframé) renvoie 0 : elle exige `*(*(gameVars+0x44C)+0xC) == 2`
  (0 hors phase physique ; forcer 2 ne suffit pas). Il faut décoder comment la coroutine des marcheurs (`0x56424`) arme ce pilotage.
* Effet visuel d'une écriture directe de position **non vérifié** (le joueur Jarvis n'est pas dans la table des 8 PNJ ; objet `CPlayerHuman` non
  localisé : la recherche par vptr tombe sur une table en lecture seule à `0x742990`).
* Caméra, saut, ragdoll à la demande, points : non commencés.

## Suite proposée
1. Vérifier visuellement l'écriture directe (placer un PNJ dans le champ de la caméra ; trouver Jarvis via la caméra `0x25488` ou le champ « joueur lancé » de `theGameVars`).
2. Décoder `0x56424` (cible du marcheur) : rediriger la cible du marcheur vers la position voulue par le stick = marche « native » avec animation.
3. Sinon : déplacement par écriture directe + animation forcée dans la coroutine.

## Compléments (27 nov., fin de soirée)
* **Placement par l'API de script qui marche** : `0x83E50(this, id, f1=x, f2=y, f3=z)` avec `id = 100000 + n° d'entrée + 1` déplace le corps keyframé du PNJ
  (`corps+0x140` progresse vers la cible, en suivant la cadence du moteur). `this` = objet `CScriptingImplementation` (vptr `0x706978`, trouvé à `0x742EC4`).
  `CPlayer+0xBF40` n'est pas mis à jour par cet appel (copie « logique », le corps fait foi). L'écriture directe de la position (corps + `+0xBF40`) persiste aussi.
* **Clips disponibles** (appel moteur `0x148FE0(char, n°)`) : #1–#3, #5 : MoveLoop(0), MoveFastLoop(1), BasicIdle(30) ; #4 : 0, 1 ; #6 : 0, 1, 29, 30 ;
  #7 : 0, 1, StopFast(2), DodgeJump(22), DodgeDuck(23), 30 ; **#0 : aucun**. `SetCharacterAnimation` (`0x6DD84(this, id, n°)`) ne fait rien si le clip n'existe pas,
  sinon joue le clip et écrit le n° dans `CPlayer+0xBF0C`, que la coroutine d'état 0 (`0x599CC`) rejoue.
* **Impasse actuelle : la caméra / Jarvis.** Aucun objet « joueur humain » n'existe dans le tas ≥ 0x40000000 avec la forme d'un CPlayer (seuls les 8 PNJ) ;
  les appels `SetCharacterAnimation` du script ne passent pas par la table de fonctions (appelés en direct), donc non interceptables. Sans la position de la
  caméra on ne peut pas vérifier visuellement ni faire suivre l'avatar. Pistes : décoder `GameCamera::Update` (`0x25488`) et son champ « cible » ; ou caméra libre
  du backend (approche A1, fichier `rsx_d3d12_backend.c` géré par la session perf) pilotée par la position de l'avatar.

## Compléments 2 (27 nov., nuit) — position de Jarvis, rendu des PNJ, caméra
* **Le joueur humain** : 5 objets `CPlayerHuman` (vptr `0x702338`) en tableau statique, pas `0xC640`, le premier (`0x009E8AE0`) est Jarvis. Sa position
  est dans son corps Havok : `*(joueur+0x6D98)+0x140` = (x, y vers le haut, z), à zéro avant le lancement puis suit le vol et l'atterrissage
  (Downtown FreePlay : vol de ~16 s, repos vers (-1,3 ; -14,3 ; -94,6)). Les champs `+0xBF40/+0xBF0C/+0xC0A0` des PNJ n'existent pas pour lui.
* **Rendu d'un PNJ déplacé : prouvé.** Une écriture directe de position (corps `+0x140`, `+0xBF40`, `+0xBF80`) téléporte bien le modèle affiché
  (capture `work\auto760_fr37\frame_01.png` : la grand-mère PNJ n°3 se retrouve sur Jarvis, sur la route). Le placement par l'API de script
  (`0x83E50`) déplace le corps mais en suivant la cible à ~1 m/s seulement.
* **Impasse nette : la caméra.** Elle suit le ragdoll de Jarvis (physique réelle), pas un champ lisible. Écrire la position de l'avatar dans le corps de
  Jarvis et dans les 8 copies de sa position trouvées en mémoire ne déplace pas la caméra (`work\auto760_fr39`). Le placement des PNJ (marche, animation
  par `SetCharacterAnimation` via l'objet script `0x742EC4`) fonctionne ; la caméra ne peut donc pas suivre l'avatar sans nouvel angle d'attaque :
  1. **Caméra du renderer** (`rsx_d3d12_backend.c`) : `VP' = VP·T` avec T = transformation monde (déplacement/rotation autour de l'avatar), `MVP' = VP·T·W`
     par dessin (c0..c3 caméra, c100..c103 objet, c104..c107 monde). Limite : le culling SPU garde le frustum d'origine (trous si l'avatar s'éloigne de Jarvis).
  2. **Faire suivre Jarvis à l'avatar** par la physique (vitesse/impulsion du corps du joueur, ou fonction moteur de repositionnement du joueur) : la caméra
     d'origine suit alors, sans trous. À décoder.
  Recommandation : tester 2 (une fonction de repositionnement du joueur existe sûrement : retry/respawn) avant d'investir dans 1.
