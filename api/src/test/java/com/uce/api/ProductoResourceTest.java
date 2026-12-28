package com.uce.api;

import com.uce.api.dto.ProductoRequest;
import com.uce.api.filter.InstanceHeaderResponseFilter;
import io.quarkus.test.junit.QuarkusTest;
import io.restassured.http.ContentType;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.emptyOrNullString;
import static org.hamcrest.Matchers.equalTo;
import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.not;
import static org.hamcrest.Matchers.notNullValue;

@QuarkusTest
class ProductoResourceTest {

    @Test
    void crudCompletoYMetadatosDeInstancia() {
        ProductoRequest crearRequest = ProductoRequest.builder()
                .nombre("Laptop ThinkPad")
                .descripcion("Portatil empresarial 16GB RAM")
                .precio(new BigDecimal("1299.99"))
                .stock(15)
                .categoria("Computacion")
                .build();

        // 1. POST /productos -> 201 Created
        Long id = given()
                .contentType(ContentType.JSON)
                .body(crearRequest)
                .when()
                .post("/productos")
                .then()
                .statusCode(201)
                .header("Location", not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("data.id", notNullValue())
                .body("data.nombre", equalTo("Laptop ThinkPad"))
                .body("data.precio", equalTo(1299.99f))
                .body("data.stock", equalTo(15))
                .body("data.categoria", equalTo("Computacion"))
                .body("instance.hostname", not(emptyOrNullString()))
                .body("instance.privateIp", not(emptyOrNullString()))
                .extract()
                .jsonPath()
                .getLong("data.id");

        // 2. GET /productos -> 200 OK
        given()
                .when()
                .get("/productos")
                .then()
                .statusCode(200)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("data.size()", greaterThanOrEqualTo(1))
                .body("data.id", hasItem(id.intValue()))
                .body("instance.hostname", not(emptyOrNullString()))
                .body("instance.privateIp", not(emptyOrNullString()));

        // 3. GET /productos/{id} -> 200 OK
        given()
                .when()
                .get("/productos/{id}", id)
                .then()
                .statusCode(200)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("data.id", equalTo(id.intValue()))
                .body("data.nombre", equalTo("Laptop ThinkPad"))
                .body("instance.hostname", not(emptyOrNullString()))
                .body("instance.privateIp", not(emptyOrNullString()));

        // 4. PUT /productos/{id} -> 200 OK
        ProductoRequest actualizarRequest = ProductoRequest.builder()
                .nombre("Laptop ThinkPad X1")
                .descripcion("Portatil ultraligera 32GB RAM")
                .precio(new BigDecimal("1599.50"))
                .stock(8)
                .categoria("Computacion")
                .build();

        given()
                .contentType(ContentType.JSON)
                .body(actualizarRequest)
                .when()
                .put("/productos/{id}", id)
                .then()
                .statusCode(200)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("data.id", equalTo(id.intValue()))
                .body("data.nombre", equalTo("Laptop ThinkPad X1"))
                .body("data.precio", equalTo(1599.50f))
                .body("data.stock", equalTo(8))
                .body("instance.hostname", not(emptyOrNullString()))
                .body("instance.privateIp", not(emptyOrNullString()));

        // 5. DELETE /productos/{id} -> 204 No Content (con headers de instancia)
        given()
                .when()
                .delete("/productos/{id}", id)
                .then()
                .statusCode(204)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()));

        // 6. GET /productos/{id} tras eliminar -> 404 Not Found
        given()
                .when()
                .get("/productos/{id}", id)
                .then()
                .statusCode(404)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("status", equalTo(404))
                .body("instance.hostname", not(emptyOrNullString()))
                .body("instance.privateIp", not(emptyOrNullString()));
    }

    @Test
    void validacionFallidaDevuelve400ConMetadatos() {
        ProductoRequest invalido = ProductoRequest.builder()
                .nombre("   ")
                .descripcion("Sin datos validos")
                .precio(new BigDecimal("-10.00"))
                .stock(-5)
                .categoria("")
                .build();

        given()
                .contentType(ContentType.JSON)
                .body(invalido)
                .when()
                .post("/productos")
                .then()
                .statusCode(400)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("status", equalTo(400))
                .body("details.size()", greaterThanOrEqualTo(3))
                .body("instance.hostname", not(emptyOrNullString()))
                .body("instance.privateIp", not(emptyOrNullString()));
    }

    @Test
    void actualizarOEliminarInexistenteDevuelve404() {
        ProductoRequest request = ProductoRequest.builder()
                .nombre("Teclado Mecanico")
                .descripcion("Switch rojo")
                .precio(new BigDecimal("85.00"))
                .stock(10)
                .categoria("Perifericos")
                .build();

        given()
                .contentType(ContentType.JSON)
                .body(request)
                .when()
                .put("/productos/{id}", 999999L)
                .then()
                .statusCode(404)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("status", equalTo(404))
                .body("instance.hostname", not(emptyOrNullString()));

        given()
                .when()
                .delete("/productos/{id}", 999999L)
                .then()
                .statusCode(404)
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_HOSTNAME, not(emptyOrNullString()))
                .header(InstanceHeaderResponseFilter.HEADER_INSTANCE_IP, not(emptyOrNullString()))
                .body("status", equalTo(404))
                .body("instance.hostname", not(emptyOrNullString()));
    }
}
