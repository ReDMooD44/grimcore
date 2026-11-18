class_name EnemyData
extends Resource

## Bir düşman türünün sayıları. Aynı .tres birden fazla düşmanda
## paylaşılır, bu yüzden çalışma anında asla değiştirilmez: anlık can
## düşmanın kendisinde durur, burada değil.
##
## Hangi bölgede hangi sayıların makul olduğu data/zones/*.tres içinde;
## rpg_test her türü kendi bölgesinin hedeflerine karşı sınıyor.

@export var display_name: String = ""
@export var max_health: int = 160
## Zırh hasarı şu oranla keser: 100 / (100 + zırh). 100 zırh yarıya
## indirir. Zırh delme, zırhın bir yüzdesini yok sayar.
@export var armor: float = 0.0

@export_group("Saldırı")
## Vuruşun hasarı, savrulması ve hitbox biçimi. Oyuncunun zırhı yok;
## düşen can doğrudan attack.damage. Kuklalarda boş: onlar saldırmıyor.
@export var attack: AttackData
## Uyarı süresi: düşman durup vuruşu gösterir. Oyuncunun kaçması ya da
## araya girip sersemletmesi için tanınan pencere; adil olmanın ölçüsü bu.
@export_range(0.1, 2.0, 0.05) var windup: float = 0.5
## Hitbox'ın açık kaldığı süre.
@export_range(0.05, 0.5, 0.01) var active: float = 0.12
## Vuruştan sonra savunmasız kaldığı süre: karşı saldırı penceresi.
@export_range(0.1, 2.0, 0.05) var recovery: float = 0.5

@export_group("Hareket ve algı")
@export var move_speed: float = 90.0
## Bu yatay mesafede oyuncuyu fark eder (dikeyde yakın olması da gerekir).
@export var aggro_range: float = 260.0
## Bu mesafede saldırmaya başlar.
@export var attack_range: float = 56.0

@export_group("Vurulunca")
## Saldırmıyorken vurulunca geri savrulmanın çarpanı. 0 ise hiç savrulmaz
## (boss). Saldırı sırasındaki vuruşlar hiçbir düşmanı durdurmaz: başladığı
## vuruşu bitirir. Böylece oyuncu bir düşmanı kombo içinde kilitleyip hiç
## karşılık görmeden öldüremez.
@export_range(0.0, 2.0, 0.05) var knockback_scale: float = 1.0
## Yanma ve zehir hasarını bu oranda azaltır. 1: bağışık. Kül Tapınağı'nın
## yaratıkları ateşe, Batık Ruh zehre dayanıklı: her eşya her yerde
## aynı işi görmesin.
@export_range(0.0, 1.0, 0.05) var burn_resist: float = 0.0
@export_range(0.0, 1.0, 0.05) var poison_resist: float = 0.0

@export_group("Menzilli")
## Menzilli düşman: yakına gelmez, mesafe korur, uyarıp mermi atar
## (Keep ve Shoot durumları). Merminin hasarı attack.damage, uyarısı
## windup, iki atış arası recovery.
@export var ranged: bool = false
@export var projectile_speed: float = 480.0
## Oyuncuyla arasında tutmaya çalıştığı mesafe.
@export var preferred_min: float = 260.0
@export var preferred_max: float = 480.0
@export var projectile_color: Color = Color(0.9, 0.85, 0.7, 1.0)
## Merminin bıraktığı yanma: düşen hasarın bu oranı.
@export_range(0.0, 2.0, 0.05) var projectile_burn: float = 0.0

@export_group("Görünüş")
@export var color: Color = Color(0.7, 0.4, 0.4, 1.0)
## Gövde, çarpışma ve hurtbox bu oranla büyür.
@export_range(0.5, 3.0, 0.05) var body_scale: float = 1.0

@export_group("Kalıcılık")
## Boss: dinlenmek ve ölmek onu geri getirmez, oyunu yeniden açmak getirir.
## Sıradan düşman dinlenince geri gelir.
@export var is_boss: bool = false
## Bölüm sonu boss'u: öldüğünde bu numaralı bölüm tamamlanır (iksir
## doldurmaz; iksirler tapınakta doluyor). 0 ise bölüm bitirmez.
@export var completes_chapter: int = 0

@export_group("Ödül")
## Yenildiği an Defter'e geçen ruh. Boss'ta: ilk kesilişin ödülü.
@export var souls: int = 0
## Yenildiği an Defter'e geçen altın. Boss'ta: ilk kesilişin ödülü.
@export var gold: int = 0
## Yalnızca boss: ilk kesilişte garanti düşen özel eşya (id). Sonraki
## kesilişlerde nadirliğinin şansıyla düşer (LootTable).
@export var first_kill_item: StringName = &""
## Yalnızca boss: ganimet listesi. Her kesilişte (ilk de dahil) her eşya
## kendi nadirliğinin şansıyla ayrı zar atar (data/loot_table.tres); sahip
## olunan eşya da düşebilir. Bu eşyalar dükkânda satılmıyor: altın yerine
## boss'u kesmek getiriyor.
@export var drops: Array[StringName] = []
## Yalnızca boss: oyun yeniden açılıp tekrar kesildiğinde verilen ruh ve
## altın. İlk ödülün küçük bir kısmı; bölgenin sıradan düşmanının ruhunun
## ~3, altınının ~5 katı. Kapat-aç-kes döngüsü bir gelir kaynağı olmasın.
@export var repeat_souls: int = 0
@export var repeat_gold: int = 0
