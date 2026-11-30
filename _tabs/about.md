---
title: Studio
icon: fas fa-info-circle
order: 4
permalink: /about/
---

Passion driven indie game studio. Two brothers. Senior devs. Building games on the side since 2018.

Currently: procedural world generation toolkit in Unity, the [GBros Toolkit]({{ '/toolkit/' | relative_url }}).

## Find us

{% for s in site.data.social %}- [{{ s.title }}]({% if s.local %}{{ s.url | relative_url }}{% else %}{{ s.url }}{% endif %})
{% endfor %}
