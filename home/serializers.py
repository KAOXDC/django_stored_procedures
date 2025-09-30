from rest_framework import serializers

class ProductoInSerializer(serializers.Serializer):
    sku = serializers.CharField(max_length=64)
    nombre = serializers.CharField(max_length=200)
    descripcion = serializers.CharField(allow_blank=True, required=False)
    precio = serializers.DecimalField(max_digits=10, decimal_places=2)
    stock = serializers.IntegerField(min_value=0, default=0)
    imagen_url = serializers.URLField(required=False, allow_null=True, allow_blank=True)
    marca_id = serializers.IntegerField(required=False, allow_null=True)
    categoria_ids = serializers.ListField(
        child=serializers.IntegerField(min_value=1),
        required=False  # puede ser vacío o ausente
    )

    def validate_precio(self, value):
        if value <= 0:
            raise serializers.ValidationError("El precio debe ser mayor que 0.")
        return value


class ProductoOutSerializer(serializers.Serializer):
    id = serializers.IntegerField()
    sku = serializers.CharField()
    nombre = serializers.CharField()
    descripcion = serializers.CharField(allow_blank=True)
    precio = serializers.DecimalField(max_digits=10, decimal_places=2)
    stock = serializers.IntegerField()
    imagen_url = serializers.CharField(allow_blank=True, allow_null=True)
    marca_id = serializers.IntegerField(allow_null=True)
    marca_nombre = serializers.CharField(allow_blank=True, required=False)
    created_at = serializers.DateTimeField()
    updated_at = serializers.DateTimeField()
    categorias = serializers.JSONField(required=False, allow_null=True)
