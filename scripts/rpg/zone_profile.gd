class_name ZoneProfile
extends Resource

## Bir bölgenin denge varsayımları: oyuncunun bölgeye girerken ve bölgeyi
## bitirirken beklenen gücü, düşmanları ve gelir hedefi.
##
## Oyunun kendisi bu dosyayı okumuyor. Burası tasarımın yazılı hali:
## düşman sayıları buradaki beklentiden türetiliyor ve rpg_test her
## düşman türünün kendi bölgesinin hedeflerini tutup tutmadığını buradan
## ölçüyor. Bir düşmanı güçlendirmek ya da bir eşyayı ucuzlatmak bu
## hedefleri bozarsa test söylüyor.
##
## Beklenen hasar: tapınak hasar statı + o noktada makul kılıcın bonusu.
## Örnek: 1. bölge sonu = 5. seviye (×1.35) + Gümüş Pala (+0.30) = ×1.65.

@export var display_name: String = ""
## Kaçıncı bölge. Testler bölgeleri bu sırayla karşılaştırıyor.
@export var order: int = 1

@export_group("Beklenen oyuncu: bölgeye girerken")
@export var entry_damage: float = 1.25
@export var entry_armor_pen: float = 0.0
@export var entry_health: int = 100

@export_group("Beklenen oyuncu: bölge sonunda")
@export var exit_damage: float = 1.65
@export var exit_armor_pen: float = 0.0
@export var exit_health: int = 200

@export_group("Düşmanlar")
## Sıradan, dinlenince geri gelen türler.
@export var enemies: Array[EnemyData] = []
## Menzilli türler. Ayrı liste: yakın dövüşçülerin savrulma ve uyarı
## varsayımları onları kapsamıyor. Gelir hesabında sıradanlarla birlikte
## sayılıyorlar (ödülleri sıradanların ortalamasında).
@export var ranged_enemies: Array[EnemyData] = []
## Bölge sonu. Oyuncu ona bölge sonundaki gücüyle varıyor.
@export var boss: EnemyData

@export_group("Gelir hedefi")
## Bölgeyi bir kez geçerken öldürülmesi beklenen sıradan düşman sayısı.
@export var enemy_count: int = 30
## Bölgedeki sandıklardan beklenen toplam altın.
@export var chest_gold: int = 0
## Bölge boyunca kazanılması hedeflenen ruh ve altın. Tapınak ve dükkân
## fiyatları bunlara göre kuruldu (docs/denge.md).
@export var souls_target: int = 800
@export var gold_target: int = 600

@export_group("Tuzaklar")
## Bu bölgedeki tuzakların vuruş hasarı. Aynı tuzak 3. bölgede daha çok
## vuruyor; kısım üreticisi (tools/gen_sections.py) tuzaklara bunu yazar.
@export var trap_damage: int = 12
