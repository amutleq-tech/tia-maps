# Tia Maps API

واجهة FastAPI أولية. نقطة `/sites/nearby` حالياً placeholder ولا تتصل بقاعدة PostGIS بعد.

## تشغيل
```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload
```

Swagger: `http://127.0.0.1:8000/docs`

فحص الحالة: `http://127.0.0.1:8000/health`

صفحة المشروع المنشورة على GitHub Pages واجهة تعريفية ثابتة؛ لا تستضيف خدمة FastAPI. شغّل الـAPI محلياً أو على خادم قبل استخدام مساراته.

قبل الإنتاج: إعداد PostgreSQL/PostGIS، migrations، المصادقة والصلاحيات، سجل التدقيق، وحدود المعدل.
