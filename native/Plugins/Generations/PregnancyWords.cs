namespace Local.Generations;

internal sealed record PregnancyWords(string Try, string Sick, string Expecting, string Kick, string Labor, string Leave,
    string News, string Movement, string Coming, string Space)
{
    internal static (string Talk, string Rub) Socials(int language) => language switch
    {
        3 => ("Parler au bébé", "Caresser le ventre"),
        4 => ("Mit dem Baby sprechen", "Bauch streicheln"),
        5 => ("Parla al pancione", "Accarezza il pancione"),
        6 => ("Hablarle al bebé", "Acariciar la barriga"),
        7 => ("Tegen de baby praten", "Buik aaien"),
        8 => ("Tal til maven", "Nus maven"),
        9 => ("Prata med magen", "Klappa magen"),
        10 => ("Snakk til magen", "Stryk over magen"),
        11 => ("Puhu vauvalle", "Silitä vatsaa"),
        14 => ("Conversar com o bebê", "Acariciar a barriga"),
        19 => ("คุยกับท้อง", "ลูบท้อง"),
        _ => ("Talk to Belly", "Rub Belly")
    };

    internal static PregnancyWords For(int language) => language switch
    {
        3 => new("Essayer de faire un bébé", "Nausées", "Enceinte", "Sentir le bébé bouger", "Accoucher", "Congé maternité",
            "{0} attend un bébé !", "{0} a senti le bébé bouger !", "Le bébé de {0} arrive !", "Faites de la place pour le berceau !"),
        4 => new("Baby machen", "Übelkeit", "Schwanger", "Das Baby spüren", "Wehen", "Mutterschutz",
            "{0} erwartet ein Baby!", "{0} spürt, wie das Baby strampelt!", "Bei {0} setzen die Wehen ein!", "Mach Platz für die Wiege!"),
        5 => new("Cerca di avere un figlio", "Nausea", "In dolce attesa", "Senti il calcio", "Travaglio", "Congedo di maternità",
            "{0} aspetta un bambino!", "{0} ha sentito un calcetto!", "Sono iniziate le doglie per {0}!", "Fai spazio per la culla!"),
        6 => new("Ir a por un bebé", "Náuseas", "Embarazada", "Sentir una patadita", "Dar a luz", "Baja por maternidad",
            "¡{0} espera un bebé!", "¡{0} ha sentido una patadita!", "¡{0} está de parto!", "¡Haz sitio para la cuna!"),
        7 => new("Een kindje proberen te krijgen", "Misselijk", "Zwanger", "De baby voelen", "Bevallen", "Zwangerschapsverlof",
            "{0} is in verwachting!", "{0} voelt de baby schoppen!", "De baby van {0} komt eraan!", "Maak plaats voor de wieg!"),
        8 => new("Prøv at få en baby", "Kvalme", "Gravid", "Mærk et spark", "Fødsel", "Barsel",
            "{0} venter en baby!", "{0} mærkede et spark!", "{0} har fået veer!", "Gør plads til vuggen!"),
        9 => new("Försök skaffa barn", "Illamående", "Gravid", "Känn en spark", "Föda barn", "Föräldraledig",
            "{0} väntar barn!", "{0} kände en spark!", "{0} ska föda!", "Gör plats för vaggan!"),
        10 => new("Prøv å få barn", "Kvalme", "Gravid", "Kjenn et spark", "Føde", "Fødselspermisjon",
            "{0} venter barn!", "{0} kjente et spark!", "Fødselen er i gang for {0}!", "Gjør plass til vuggen!"),
        11 => new("Yritä saada vauva", "Pahoinvointi", "Raskaana", "Tunne potku", "Synnytä", "Äitiysloma",
            "{0} odottaa vauvaa!", "{0} tunsi potkun!", "{0} synnyttää!", "Tee tilaa kehdolle!"),
        14 => new("Tentar ter um bebê", "Enjoo", "Grávida", "Sentir um chute", "Dar à luz", "Licença-maternidade",
            "{0} está esperando um bebê!", "{0} sentiu um chute!", "{0} entrou em trabalho de parto!", "Abra espaço para o berço!"),
        19 => new("ลองมีลูก", "แพ้ท้อง", "กำลังตั้งครรภ์", "รู้สึกถึงลูกดิ้น", "คลอดลูก", "ลาคลอด",
            "{0} กำลังตั้งครรภ์!", "{0} รู้สึกถึงลูกดิ้น!", "{0} กำลังจะคลอด!", "จัดที่ให้เปลใกล้คุณแม่!"),
        _ => new("Try for Baby", "Morning Sickness", "Expecting a Baby", "Feel Baby Kick", "Give Birth", "Maternity Leave",
            "{0} is expecting a baby!", "{0} felt the baby kick!", "{0} is going into labor!", "Make room for a cradle near the mother!")
    };
}
