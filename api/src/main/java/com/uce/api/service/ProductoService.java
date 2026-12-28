package com.uce.api.service;

import com.uce.api.dto.ProductoRequest;
import com.uce.api.dto.ProductoResponse;
import com.uce.api.entity.Producto;
import com.uce.api.exception.ProductoNotFoundException;
import com.uce.api.repository.ProductoRepository;
import io.quarkus.panache.common.Sort;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;
import jakarta.transaction.Transactional;

import java.util.List;

@ApplicationScoped
public class ProductoService {

    private final ProductoRepository productoRepository;

    @Inject
    public ProductoService(ProductoRepository productoRepository) {
        this.productoRepository = productoRepository;
    }

    public List<ProductoResponse> listarTodos() {
        return productoRepository.listAll(Sort.ascending("id"))
                .stream()
                .map(ProductoResponse::fromEntity)
                .toList();
    }

    public ProductoResponse obtenerPorId(Long id) {
        Producto producto = productoRepository.findByIdOptional(id)
                .orElseThrow(() -> new ProductoNotFoundException(id));
        return ProductoResponse.fromEntity(producto);
    }

    @Transactional
    public ProductoResponse crear(ProductoRequest request) {
        Producto producto = Producto.builder()
                .nombre(request.getNombre().trim())
                .descripcion(request.getDescripcion() != null ? request.getDescripcion().trim() : null)
                .precio(request.getPrecio())
                .stock(request.getStock())
                .categoria(request.getCategoria().trim())
                .build();

        productoRepository.persist(producto);
        return ProductoResponse.fromEntity(producto);
    }

    @Transactional
    public ProductoResponse actualizar(Long id, ProductoRequest request) {
        Producto producto = productoRepository.findByIdOptional(id)
                .orElseThrow(() -> new ProductoNotFoundException(id));

        producto.setNombre(request.getNombre().trim());
        producto.setDescripcion(request.getDescripcion() != null ? request.getDescripcion().trim() : null);
        producto.setPrecio(request.getPrecio());
        producto.setStock(request.getStock());
        producto.setCategoria(request.getCategoria().trim());

        return ProductoResponse.fromEntity(producto);
    }

    @Transactional
    public void eliminar(Long id) {
        boolean deleted = productoRepository.deleteById(id);
        if (!deleted) {
            throw new ProductoNotFoundException(id);
        }
    }
}
