import json
from django.db import connection, transaction
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from .serializers import ProductoInSerializer, ProductoOutSerializer

def dictfetchall(cursor):
    "Convierte rows a dicts."
    cols = [col[0] for col in cursor.description]
    return [dict(zip(cols, row)) for row in cursor.fetchall()]

class ProductosListCreateView(APIView):
    # GET /api/productos/
    def get(self, request):
        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_listar')
            rows = dictfetchall(cursor)
        # Normalizar campos JSON si vienen como str
        for r in rows:
            if isinstance(r.get('categorias'), str):
                try:
                    r['categorias'] = json.loads(r['categorias'])
                except Exception:
                    pass
        data = ProductoOutSerializer(rows, many=True).data
        return Response({"success": True, "data": data}, status=status.HTTP_200_OK)

    # POST /api/productos/
    @transaction.atomic
    def post(self, request):
        ser = ProductoInSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        payload = ser.validated_data

        categoria_json = json.dumps(payload.get('categoria_ids', []))
        args = [
            payload['sku'],
            payload['nombre'],
            payload.get('descripcion', ''),
            str(payload['precio']),   # asegurar string para DECIMAL
            int(payload.get('stock', 0)),
            payload.get('imagen_url', None),
            payload.get('marca_id', None),
            categoria_json
        ]

        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_crear', args)
            row = dictfetchall(cursor)[0]
            new_id = row['id_creado']

        # devolver el creado
        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_por_id', [new_id])
            prod = dictfetchall(cursor)[0]

        if isinstance(prod.get('categorias'), str):
            try:
                prod['categorias'] = json.loads(prod['categorias'])
            except Exception:
                pass

        data = ProductoOutSerializer(prod).data
        return Response({"success": True, "data": data}, status=status.HTTP_201_CREATED)


class ProductoDetailView(APIView):
    # GET /api/productos/{id}/
    def get(self, request, id):
        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_por_id', [id])
            rows = dictfetchall(cursor)
        if not rows:
            return Response({"success": False, "error": "No encontrado"}, status=404)
        prod = rows[0]
        if isinstance(prod.get('categorias'), str):
            try:
                prod['categorias'] = json.loads(prod['categorias'])
            except Exception:
                pass
        data = ProductoOutSerializer(prod).data
        return Response({"success": True, "data": data}, status=200)

    # PUT /api/productos/{id}/
    @transaction.atomic
    def put(self, request, id):
        ser = ProductoInSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        payload = ser.validated_data

        categoria_json = json.dumps(payload.get('categoria_ids', []))
        args = [
            id,
            payload['sku'],
            payload['nombre'],
            payload.get('descripcion', ''),
            str(payload['precio']),
            int(payload.get('stock', 0)),
            payload.get('imagen_url', None),
            payload.get('marca_id', None),
            categoria_json
        ]
        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_actualizar', args)
            _ = dictfetchall(cursor)

        # devolver actualizado
        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_por_id', [id])
            rows = dictfetchall(cursor)

        if not rows:
            return Response({"success": False, "error": "No encontrado después de actualizar"}, status=404)

        prod = rows[0]
        if isinstance(prod.get('categorias'), str):
            try:
                prod['categorias'] = json.loads(prod['categorias'])
            except Exception:
                pass

        data = ProductoOutSerializer(prod).data
        return Response({"success": True, "data": data}, status=200)

    # DELETE /api/productos/{id}/
    @transaction.atomic
    def delete(self, request, id):
        with connection.cursor() as cursor:
            cursor.callproc('sp_producto_borrar', [id])
            _ = dictfetchall(cursor)
        return Response(status=204)
