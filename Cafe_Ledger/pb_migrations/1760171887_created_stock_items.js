/// <reference path="../pb_data/types.d.ts" />
migrate((app) => {
  const collection = new Collection({
    "createRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "deleteRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "fields": [
      {
        "autogeneratePattern": "[a-z0-9]{15}",
        "hidden": false,
        "id": "text3208210256",
        "max": 15,
        "min": 15,
        "name": "id",
        "pattern": "^[a-z0-9]+$",
        "presentable": false,
        "primaryKey": true,
        "required": true,
        "system": true,
        "type": "text"
      },
      {
        "cascadeDelete": false,
        "collectionId": "pbc_3107173924",
        "hidden": false,
        "id": "relation3544843437",
        "maxSelect": 1,
        "minSelect": 0,
        "name": "product",
        "presentable": false,
        "required": false,
        "system": false,
        "type": "relation"
      },
      {
        "autogeneratePattern": "",
        "hidden": false,
        "id": "text261109956",
        "max": 0,
        "min": 0,
        "name": "sku",
        "pattern": "",
        "presentable": false,
        "primaryKey": false,
        "required": false,
        "system": false,
        "type": "text"
      },
      {
        "hidden": false,
        "id": "number2683508278",
        "max": null,
        "min": 0,
        "name": "quantity",
        "onlyInt": false,
        "presentable": false,
        "required": false,
        "system": false,
        "type": "number"
      },
      {
        "hidden": false,
        "id": "select3703245907",
        "maxSelect": 1,
        "name": "unit",
        "presentable": false,
        "required": false,
        "system": false,
        "type": "select",
        "values": [
          "pcs",
          "bag",
          "box",
          "bottle",
          "cup"
        ]
      },
      {
        "hidden": false,
        "id": "number246851426",
        "max": null,
        "min": 10,
        "name": "lowThreshold",
        "onlyInt": false,
        "presentable": false,
        "required": false,
        "system": false,
        "type": "number"
      },
      {
        "hidden": false,
        "id": "autodate2990389176",
        "name": "created",
        "onCreate": true,
        "onUpdate": false,
        "presentable": false,
        "system": false,
        "type": "autodate"
      },
      {
        "hidden": false,
        "id": "autodate3332085495",
        "name": "updated",
        "onCreate": true,
        "onUpdate": true,
        "presentable": false,
        "system": false,
        "type": "autodate"
      }
    ],
    "id": "pbc_2382354120",
    "indexes": [],
    "listRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "name": "stock_items",
    "system": false,
    "type": "base",
    "updateRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "viewRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\""
  });

  return app.save(collection);
}, (app) => {
  const collection = app.findCollectionByNameOrId("pbc_2382354120");

  return app.delete(collection);
})
