# Slugterra Open World — Prototipo Fase 1 (protagonista)

Scaffold per la Fase 1 della roadmap: CharacterBody3D, movimento
(camminare/correre con stamina), salto, camera in terza persona su
SpringArm3D (con collisione, per non attraversare le pareti).

Il protagonista non e' piu' una capsula nuda: e' un modellino low-poly
costruito con primitive (gambe, busto, braccia, testa, berretto, occhialini)
che cammina con un ciclo di animazione procedurale (niente AnimationPlayer:
solo seno/coseno applicati ai pivot di gambe/braccia in `player.gd`).

**Nota sul design**: lo stile — berretto, occhialini, gilet, corporatura da
giovane esploratore — e' un'interpretazione originale dell'archetipo
"slinger protagonista" ispirato al genere, non una replica del design di un
personaggio esistente con copyright. Colori, proporzioni e forme sono
tutti parametri facili da cambiare (vedi sotto) o da sostituire del tutto
con un modello definitivo in seguito.

## Come aprirlo

1. Apri Godot 4.x (consigliato 4.3+).
2. "Import" -> seleziona questa cartella (quella con `project.godot`).
3. Premi Play (F5): la scena principale e' `scenes/main.tscn`.

## Controlli

- **W A S D**: movimento
- **Shift**: sprint (consuma stamina, si rigenera camminando/fermi)
- **Spazio**: salto
- **Mouse**: rotazione camera (yaw sul personaggio, pitch sulla camera)
- **Esc**: libera/ricattura il cursore

## Struttura

```
project.godot
scenes/
  main.tscn      -> scena di test: pavimento, luce/ambiente, player
  player.tscn     -> CharacterBody3D + modellino low-poly + SpringArm3D/Camera3D
scripts/
  player.gd       -> movimento, salto, stamina, camera, animazione procedurale
  main.gd         -> imposta l'angolazione della luce a runtime
```

`CharacterModel` dentro `player.tscn` e' il rig visivo: `LeftLegPivot` /
`RightLegPivot` (anche/hip) e `LeftArmPivot` / `RightArmPivot` (spalle) sono
i nodi che `player.gd` ruota ogni frame per far "camminare" il personaggio;
`Torso`, `Head`, `Cap`, `CapBrim`, `Goggles` sono mesh statiche attaccate.

## Parametri esposti (Inspector su Player)

Velocita' di camminata/corsa, velocita' di salto, accelerazione, stamina
(massimo, drain, rigenerazione, soglia minima per sprintare), sensibilita'
mouse, limiti di pitch camera, e ora anche il ciclo di camminata (velocita'
del ciclo, ampiezza dell'oscillazione, dondolio in idle) sono tutti
`@export`: regolabili senza toccare il codice.

## Note per i prossimi passi

- Nessun Input Map personalizzato: i tasti sono letti direttamente
  (`Input.is_physical_key_pressed`) per evitare di dover configurare azioni
  a mano in questa fase. Quando si passera' a input piu' complesso (blaster,
  equip slug) conviene migrare a un Input Map vero e proprio.
- La capsula e' un placeholder: la logica di movimento e' separata dal
  modello visivo, quindi si potra' sostituire il `MeshInstance3D`/
  `CollisionShape3D` con un modello definitivo senza toccare `player.gd`.
- Verificato solo per sintassi/coerenza (nessun headless/Godot disponibile in
  questo ambiente): apri il progetto in editor e controlla che tutto carichi
  senza errori prima di proseguire.
