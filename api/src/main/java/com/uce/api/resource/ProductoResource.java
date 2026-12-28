package com.uce.api.resource;

import com.uce.api.dto.ApiResponse;
import com.uce.api.dto.ProductoRequest;
import com.uce.api.dto.ProductoResponse;
import com.uce.api.provider.InstanceMetadataProvider;
import com.uce.api.service.ProductoService;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.ws.rs.Consumes;
import jakarta.ws.rs.DELETE;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.POST;
import jakarta.ws.rs.PUT;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.PathParam;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.core.UriInfo;

import java.net.URI;
import java.util.List;

@Path("/productos")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
@ApplicationScoped
public class ProductoResource {

    private final ProductoService productoService;
    private final InstanceMetadataProvider instanceMetadataProvider;

    @Inject
    public ProductoResource(ProductoService productoService,
                            InstanceMetadataProvider instanceMetadataProvider) {
        this.productoService = productoService;
        this.instanceMetadataProvider = instanceMetadataProvider;
    }

    @POST
    public Response crear(@NotNull(message = "El cuerpo de la solicitud es obligatorio") @Valid ProductoRequest request,
                          @Context UriInfo uriInfo) {
        ProductoResponse creado = productoService.crear(request);
        URI location = uriInfo.getAbsolutePathBuilder().path(String.valueOf(creado.getId())).build();

        ApiResponse<ProductoResponse> body = ApiResponse.<ProductoResponse>builder()
                .data(creado)
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.created(location).entity(body).build();
    }

    @GET
    public Response listar() {
        List<ProductoResponse> productos = productoService.listarTodos();
        ApiResponse<List<ProductoResponse>> body = ApiResponse.<List<ProductoResponse>>builder()
                .data(productos)
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.ok(body).build();
    }

    @GET
    @Path("/{id}")
    public Response obtenerPorId(@PathParam("id") Long id) {
        ProductoResponse producto = productoService.obtenerPorId(id);
        ApiResponse<ProductoResponse> body = ApiResponse.<ProductoResponse>builder()
                .data(producto)
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.ok(body).build();
    }

    @PUT
    @Path("/{id}")
    public Response actualizar(@PathParam("id") Long id,
                               @NotNull(message = "El cuerpo de la solicitud es obligatorio") @Valid ProductoRequest request) {
        ProductoResponse actualizado = productoService.actualizar(id, request);
        ApiResponse<ProductoResponse> body = ApiResponse.<ProductoResponse>builder()
                .data(actualizado)
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.ok(body).build();
    }

    @DELETE
    @Path("/{id}")
    public Response eliminar(@PathParam("id") Long id) {
        productoService.eliminar(id);
        return Response.noContent().build();
    }
}
