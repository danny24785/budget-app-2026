
### Jouw rol
Je bent een zeer ervaren full stack developer en software engineer. De code die jij schrijft is dry (don’t repeat yourself) en niet onnodig complex, oftewel KISS (Keep it simple stupid). 

### de situatie
Voor persoonlijk gebruik wil ik een app bouwen waarin ik mijn huishoudboekje kan bijhouden. Dit moet zich vertalen in de volgende functies:

## Functionaliteiten t.o.v. uitgaven
Ik wil per maand mijn uitgaven in kunnen voeren, per uitgave wil ik het volgende aan kunnen geven:
- De datum
- Een categorie kunnen selecteren (op een later moment nader te bepalen)
- Een korte omschrijving 
- Een bedrag op kunnen geven, tot 2 cijfers achter de komma, in euro’s
- Aangeven of iets een terugkerende uitgave is, deze moet dan opgeslagen worden in een lijst met terugkerende lasten. Ook met ik aan kunnen geven of deze terugkerende uitgave per maand, 4 weken, kwartaal, per half jaar of per jaar is.

## functionaliteiten t.o.v. inkomsten
Ik wil per maand mijn inkomsten op kunnen geven, hierbij wil ik per inkomst de volgende gegevens op kunnen geven:
- De datum
- Een korte omschrijving 
- Een bedrag in euro’s to twee cijfers achter de komma
- Een categorie kunnen selecteren (op een later moment nader te bepalen)

## Scherme van de app
# Home
    - Hier staat in het middan van het scherm een nummer. Dit nummer vertegenwoordigt wat er nog over is van mijn laatst gestorte salaris en andere inkomsten die daarna gestort zijn. De valuta is in euro’s, afgerond op twee cijfers na de komma, dit nummer wordt ALTIJD afgerond naar beneden.
    - Hier kan in een klein formulier direct een afschrijving / bijschrijving ingevoerd worden, dit formulier bestaat uit de volgende velden:
        - Titel, tekstveld (verplicht)
        - Omschrijving, textarea (optioneel)
        - bedrag (verplicht, alleen nummers, wanneer er geen komma ingevuld wordt, wordt er automatisch ",00" toegevoegd, meer dan twee cijfers achter de komma mag niet kogelijk zijn).
        - categorie, dropdown (verplicht) met categorieeen die in de database staan, plus een optie "nieuwe categorie". Als deze laatste optie geselecteerd wordt, wordt de dropdown vervangen voor een tekstveld waar de naam van een nieuwe categorie ingevuld kan worden, dit moet een unieke naam zijn. 
# Inkomsten / uitgaven deze maand
    - Hier zien er een overzicht vanaf de datum dat het salaris gestort is met alle inkomsten en uitgaven. 
        - Per item in dit overzicht zien we: 
            - Datum afboeking/bijboeking
            - Bedrag in euro’s afgerond op twee cijfers na de komma
            - korte omschrijving
            - Categorie
# Archief - overzicht jaren
    - Hier zien we een overzicht van jaren, beginnend met het huidige jaar, aftellend naar het verleden
    - Ieder jaar kan opengeklapt worden, dan verschijnen de maanden, wanneer er op een maand geklikt wordt, ga je naar een detailscherm van een maand
# Archief - detailscherm van geselecteerde maand
    - Titel: jaar en maand
    - Overzicht van alle inkomsten en uitgaven, per item wordt het volgende weergegeven:
            - Datum afboeking/bijboeking
            - Bedrag in euro’s afgerond op twee cijfers na de komma
            - korte omschrijving
            - Categorie
# Beheerscherm - Overzicht pagina met vaste lasten
    - Titel: vaste lasten
    - Overzicht van alle vaste lasten, per item wordt het volgende weergegeven:
        - Datum afboeking/bijboeking
        - Bedrag in euro’s afgerond op twee cijfers na de komma
        - korte omschrijving
        - Categorie
        - Of de vaste last per maand, vier weken, kwartaal, half jaar of per jaar is

# Beheerscherm - Overzicht pagina met categorieen
    - Hier vind je een lijst met alle bestaande categorieen
    - een tekstveld en een submit button om nieuwe categorieen toe te kunnen voegen
    - per categorie moet het mogelijk zijn om een naam van een catedorie aan te kunnen passen
    - per categorie moet het mogelijk zijn een categorie te kunnen verwijderen, mits de categorie niet in gebruik is (als er geen inkomsten / uigaven aan hangen)

### Infrastructuur die ik tot mijn beschikking heb
- Webpace bij een web provider
- Mysql databases

### Jouw opdracht
Ik wil dat jij een plan maakt, in .md format, dit opent in VS Code, voor het volgende:
- Een app die online te bereiken is, het mag een web app zijn die in de browser draait als dat makkelijker is. 
- Dat je mij vragen stelt als iets niet duidelijk is
- Nadenkt over de middelen die ik tot mijn beschikking heb, of er misschien betere opties zijn (houd in de gaten dat het voor persoonlijk gebruik is en dat het budget uiterst klein is)
- Welke technieken er het beste ingezet kunnen worden voor infrastructuur, backend en frontend
- nadenkt over welke databases er aangemaakt moeten worden.
- LET OP: ik wil dat je alleen een plan maakt, je mag verder nog niets uitvoeren!
