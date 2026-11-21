class_name StoryText
extends RefCounted

## Hikayenin bütün metni tek yerde: Kara Çekirdek.
##
## Kor tarikatı yüz yıl karanlığı yaktı. Krallığın altında Kara Çekirdek
## uyandı: ölüleri kemiğe, yananları küle çeviren lanetli taş. Tarikatın son
## şövalyesi iner: Mahzen Bekçisi kapıyı tutar, Boğulmuş Kral şehrini
## çekirdeği saklamak için suya gömmüştür, Kül Lordu onu besler. Tapınaklar
## düşmüş şövalyelerin korları, ruhlar çekirdeğin çaldıkları.

const INTRO: Array[String] = [
	"Kor tarikatı yüz yıl boyunca karanlığı yaktı.",
	"Sonra krallığın altında bir şey uyandı:\nKara Çekirdek.",
	"Ölen kemiğe döndü, yanan küle.\nTarikat birer birer söndü.",
	"Geriye bir kor kaldı.\nSen.",
	"İn. Çekirdeği bul. Söndür.",
]

## Bölgeye ilk girişte: [başlık, alt satır].
const ZONES := {
	"z1": ["Unutulmuş Mahzen", "Ölüler burada uyumaz."],
	"z2": ["Batık Kale", "Kral şehrini suya gömdü; sırrını da."],
	"z3": ["Kül Tapınağı", "Burada ateş ısıtmaz, yer."],
}

## Boss verisinin dosya adı -> [uyanınca, düşünce].
const BOSSES := {
	&"z1_mahzen_bekcisi": ["Bekçi: \"Kapıyı yüz yıldır tutarım. Bir korla açılmaz.\"",
		"Bekçi: \"Kapı... açık. Aşağıda kral bekler.\""],
	&"z2_bogulmus_kral": ["Kral: \"Şehrimi suya verdim ki o uyusun. Sen onu uyandıracaksın.\"",
		"Kral: \"Sular çekiliyor... Çekirdeğin ateşi seni de yakacak.\""],
	&"z3_kul_lordu": ["Kül Lordu: \"Tarikatın sonuncusu. Seni de ona yedireceğim.\"",
		"Kül Lordu: \"Çekirdek... çıplak kaldı.\""],
}

## Son boss düşünce oyunun sonu.
const FINAL_BOSS := &"z3_kul_lordu"

const ENDING: Array[String] = [
	"Kül Lordu düştü.",
	"Kara Çekirdek önünde atıyor;\nçaldığı ruhlar içinde dönüyor.",
	"Korunu ona bastırdın.",
	"Çekirdek çatladı.\nKor söndü mü, yoksa yeni mi yandı?",
	"GRIMCORE\n\nOynadığın için teşekkürler.",
]
