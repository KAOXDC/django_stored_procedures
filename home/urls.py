from django.urls import path
from .views import ProductosListCreateView, ProductoDetailView

urlpatterns = [
    path('productos/', ProductosListCreateView.as_view(), name='productos-list'),
    path('productos/<int:id>/', ProductoDetailView.as_view(), name='productos-detail'),
]
