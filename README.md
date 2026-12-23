<div align="center">

# 📊 SAP Performance Dashboard

**Analyser la performance d’un système SAP et repérer les temps de réponse anormaux.**

![Python](https://img.shields.io/badge/Python-4A1538) ![Streamlit](https://img.shields.io/badge/Streamlit-D6457F) ![Statut](https://img.shields.io/badge/Statut-Prototype-8E2F63)

Stage en Data Science et dashboarding · Avaxia Group · 2025

</div>

> 🔒 **Confidentialité :** les données et le code source appartiennent à l’entreprise et ne sont pas publiés. Ce dépôt présente uniquement des aperçus du prototype, sans nom d’utilisateur.

## 🎯 Objectif

Transformer les traces techniques d’un système SAP en indicateurs lisibles, pour voir quand le système est chargé et quelles transactions méritent une analyse.

## ✨ Modules

| Module | Question traitée |
|---|---|
| Mémoire | Où la mémoire est-elle consommée ? |
| Transactions utilisateurs | Quels usages sollicitent le plus le système ? |
| Statistiques horaires | À quelles heures la charge est-elle la plus forte ? |
| Base de données (Hitlist) | Quels rapports coûtent le plus en temps et en appels ? |
| Work processes | Comment se comportent les processus SAP ? |
| Traces SQL | Quelles requêtes prennent le plus de temps ? |
| Utilisateurs | Comment se répartissent les types de comptes ? |
| Détection d’anomalies | Quels temps de réponse dépassent le seuil ? |

## 🖼️ Aperçu du prototype

### Détection d’anomalies
Le seuil est calculé à partir de la moyenne et de l’écart-type des temps de réponse, avec un multiplicateur réglable.

![Réglage du seuil](captures/seuil-anomalies.png)
![Anomalies mises en évidence](captures/detection-anomalies.png)

### Charge du système
![Appels physiques par tranche horaire](captures/statistiques-horaires.png)
![Tranches horaires les plus chargées](captures/charge-io.png)

---

**Auteure :** [Farah Ghazouani](https://github.com/farahghazouani) · [LinkedIn](https://www.linkedin.com/in/farah-ghazouani/)
