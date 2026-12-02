# Rig a pezzi del Manichino (G0), spento

`Personaggio.gd` monta un personaggio a pezzi (Skeleton2D, Bone2D, Sprite2D, AnimationPlayer) dal rig esportato dal Manichino FURO.
Nella tappa G0.5 il gioco disegna i personaggi come la web app (`scripts/g/g5_persone.gd`), quindi questo rig non si usa.
La cartella ha un `.gdignore`: Godot non la carica. Per riaccenderlo quando ci sono i disegni di Gem: togliere il `.gdignore`,
mettere `Furo.USA_RIG_MANICHINO = true` e collegarlo in `draw_ped` (G0 usava 40 px/m, ora il mondo è 10 px/m come la web app).
