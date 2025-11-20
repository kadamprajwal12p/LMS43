<?php
// Load environment variables from .env file
require_once __DIR__ . '/../load_env.php';

// Never display errors as HTML - error_handler.php handles all errors as JSON
ini_set('display_errors', 0);
error_reporting(E_ALL);

class Database {
    // Automatically detect environment for flexible deployment
    private $host;
    private $port;
    private $db_name;
    private $username;
    private $password;
    private $is_postgres = false;
    public $conn;

    public function __construct() {
        // MYSQL ONLY - Default Configuration
        $this->host = getenv('MYSQL_HOST');
        $this->port = getenv('MYSQL_PORT') ?: "3306";
        $this->db_name = getenv('MYSQL_DATABASE');
        $this->username = getenv('MYSQL_USER');
        $this->password = getenv('MYSQL_PASSWORD');
        $this->is_postgres = false;
        
        // Validate required MySQL credentials
        if (!$this->host || !$this->db_name || !$this->username || !$this->password) {
            $missing = [];
            if (!$this->host) $missing[] = 'MYSQL_HOST';
            if (!$this->db_name) $missing[] = 'MYSQL_DATABASE';
            if (!$this->username) $missing[] = 'MYSQL_USER';
            if (!$this->password) $missing[] = 'MYSQL_PASSWORD';
            
            $envPath = realpath(__DIR__ . '/../../.env');
            $message = 'Missing MySQL credentials: ' . implode(', ', $missing) . '. ';
            $message .= '.env file ' . ($envPath ? 'found at: ' . $envPath : 'NOT FOUND! Please create .env file in project root.');
            
            throw new Exception($message);
        }
    }

    public function getConnection() {
        $this->conn = null;
        try {
            // MySQL connection ONLY
            $dsn = "mysql:host={$this->host};port={$this->port};charset=utf8mb4";
                
                // First check if we can connect to MySQL without specifying a database
                $tempConn = new PDO($dsn, $this->username, $this->password, [
                    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                    PDO::ATTR_TIMEOUT => 300
                ]);
                
                // Set charset using exec (more compatible across PHP versions)
                $tempConn->exec("SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci");
                
                // Check if database exists
                $stmt = $tempConn->query("SHOW DATABASES LIKE '{$this->db_name}'");
                if ($stmt->rowCount() === 0) {
                    // Create the database with proper charset
                    $tempConn->exec("CREATE DATABASE IF NOT EXISTS {$this->db_name} 
                        CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
                    error_log("Database {$this->db_name} created successfully");
                }
                
                // Connect to the specific database
                $this->conn = new PDO(
                    $dsn . ";dbname={$this->db_name}",
                    $this->username,
                    $this->password,
                    [
                        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                        PDO::ATTR_TIMEOUT => 300
                    ]
                );
                $this->conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
                
                // Ensure UTF-8 charset is used for the connection
                $this->conn->exec("SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci");
                $this->conn->exec("SET CHARACTER SET utf8mb4");
                
                // Check if tables exist, create them if not
                $stmt = $this->conn->query("SHOW TABLES LIKE 'users'");
                if ($stmt->rowCount() === 0) {
                    $this->setupDatabase();
                }
            
            return $this->conn;
        } catch(PDOException $e) {
            header('Content-Type: application/json; charset=UTF-8');
            echo json_encode([
                "error" => "Database connection failed", 
                "details" => $e->getMessage(),
                "code" => $e->getCode()
            ]);
            exit;
        }
    }
    
    private function setupDatabase() {
        // MySQL setup file only
        $sqlFile = __DIR__ . '/../../database_schema.sql';
        
        if (file_exists($sqlFile)) {
            try {
                $sql = file_get_contents($sqlFile);
                
                // For MySQL, split by semicolons
                $statements = array_filter(array_map('trim', explode(';', $sql)));
                
                foreach ($statements as $statement) {
                    if (!empty($statement) && !preg_match('/^(USE |--)/i', $statement)) {
                        $this->conn->exec($statement);
                    }
                }
                error_log("MySQL database tables created successfully");
            } catch (PDOException $e) {
                error_log("Error setting up database: " . $e->getMessage());
                throw $e;
            }
        } else {
            error_log("SQL setup file not found: {$sqlFile}");
            throw new Exception("MySQL setup file not found");
        }
    }
}