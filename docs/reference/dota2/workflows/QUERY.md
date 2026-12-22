# Загрузка минимума контекста: запросы
CSV с BOM, для Python encoding="utf-8-sig". Сначала выводить только 15–50 строк. Например, открыть из корня базы:
```python
import csv
with open("resources/units.csv", encoding="utf-8-sig") as f:
    rows = csv.DictReader(f)
    for r in rows:
        if r["dataset"] == "frosthaven" and ("pinecone" in r["unit"] or "tusk" in r["unit"]):
            print(r["unit"], r["model"], r["abilities"], r["model_current"], r["source"])
```
Поиск актуальных курьеров:
```python
import csv
with open("resources/assets.csv", encoding="utf-8-sig") as f:
    for r in csv.DictReader(f):
        if r["dataset"]=="base" and r["kind"]=="vmdl" and "courier/" in r["path"] and ("winter" in r["path"] or "snow" in r["path"]):
            print(r["path"])
```
Найти первоисточники для motion:
```python
import csv,itertools
with open("pve/lua_index.csv", encoding="utf-8-sig") as f:
    s=(r for r in csv.DictReader(f) if r["coverage"]=="content_scanned" and "motion" in r["tags"].split(";"))
    for r in itertools.islice(s,25): print(r["dataset"],r["path"],r["source"])
```
Если имя способности найдено в units.csv, но не находится в ability_index, она может быть базовой, нативной или определённой внешней зависимостью. Не объявлять ability недействительной. Найти ее BaseClass/ScriptFile, затем конкретный источник, не загружать весь старый npcs файл.
   
Для CP искать по dataset + particle path в resource_references, затем в control_points по **тому же исходному файлу**, затем прочитать тело функции. Псевдонимы вроде nFXIndex встречаются в сотнях файлов. Для activity искать по точному символу в activity_references; проверить sequence в модели.
   
Для агентного использования лучше хранить ZIP/распакованный каталог отдельно от runtime addon. Не включать сотни Markdown в контекст по умолчанию. При обновлении patch сравнивать source commit/manifest, а не повторять исследование героев.
