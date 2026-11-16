class_name EnemyData
extends Resource

## Bir düşman türünün sayıları. Aynı .tres birden fazla düşmanda
## paylaşılır, bu yüzden çalışma anında asla değiştirilmez: anlık can
## düşmanın kendisinde durur, burada değil.

@export var display_name: String = ""
@export var max_health: int = 160
## Zırh hasarı şu oranla keser: 100 / (100 + zırh). 100 zırh yarıya
## indirir. Zırh delme, zırhın bir yüzdesini yok sayar.
@export var armor: float = 0.0

@export_group("Ödül")
## Yenildiği an Defter'e geçen ruh.
@export var souls: int = 0
## Yenildiği an Defter'e geçen altın.
@export var gold: int = 0
