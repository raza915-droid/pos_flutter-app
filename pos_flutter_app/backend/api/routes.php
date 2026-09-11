<?php
// This file defines the API routes for the application, mapping URLs to controller actions.

require_once 'controllers/pos_controller.php';

$router = new Router();

// Define routes for sales transactions
$router->post('/sales', 'POSController@createSale');
$router->get('/sales', 'POSController@getSales');
$router->get('/sales/{id}', 'POSController@getSaleById');

// Define routes for branches
$router->get('/branches', 'BranchController@getBranches');
$router->post('/branches', 'BranchController@createBranch');
$router->get('/branches/{id}', 'BranchController@getBranchById');
$router->put('/branches/{id}', 'BranchController@updateBranch');
$router->delete('/branches/{id}', 'BranchController@deleteBranch');

// Define routes for products
$router->get('/products', 'ProductController@getProducts');
$router->post('/products', 'ProductController@createProduct');
$router->get('/products/{id}', 'ProductController@getProductById');
$router->put('/products/{id}', 'ProductController@updateProduct');
$router->delete('/products/{id}', 'ProductController@deleteProduct');

// Handle the request
$router->dispatch();
?>