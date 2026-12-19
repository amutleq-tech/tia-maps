# Tia Maps API

واجهة FastAPI أولية. نقطة `/sites/nearby` حالياً placeholder ولا تتصل بقاعدة PostGIS بعد.

## تشغيل
```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

Swagger: `http://127.0.0.1:8000/docs`

قبل الإنتاج: إعداد PostgreSQL/PostGIS، migrations، المصادقة والصلاحيات، سجل التدقيق، وحدود المعدل.
