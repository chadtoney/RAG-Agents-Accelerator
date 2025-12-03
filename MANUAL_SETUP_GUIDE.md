# Manual Azure Setup Guide for RAG Agents Accelerator

This guide will walk you through manually creating all required Azure resources using the Azure Portal. Follow the steps in order.

## Prerequisites
- Azure Subscription with appropriate permissions
- SQL Server admin credentials (you'll choose these)
- Azure AD App Registration (for Bot authentication)

---

## Resources to Create

### 1. **Resource Group**
**Service**: Resource Group  
**Purpose**: Container for all resources

**Steps**:
1. Go to Azure Portal → Resource Groups → Create
2. Choose your subscription
3. Resource group name: `rg-rag-agents-accelerator` (or your choice)
4. Region: Choose your preferred region
5. Click **Review + Create** → **Create**

---

### 2. **Azure OpenAI Service**
**Service**: Azure OpenAI  
**Purpose**: Hosts GPT and embedding models

**Steps**:
1. Search for "Azure OpenAI" → Create
2. **Subscription**: Your subscription
3. **Resource group**: Select the one you created
4. **Region**: East US, East US 2, or Canada East (check availability)
5. **Name**: `openai-rag-agents` (must be globally unique)
6. **Pricing tier**: Standard S0
7. Click **Review + Create** → **Create**

**After creation, deploy models**:
1. Go to Azure AI Foundry or Azure OpenAI Studio
2. Deploy these models:
   - **GPT-4o** (or gpt-4.1) - Deployment name: `gpt-4o`
   - **GPT-4o-mini** (or gpt-4.1-mini) - Deployment name: `gpt-4o-mini`
   - **text-embedding-3-large** - Deployment name: `text-embedding-3-large`
   - Optional: `gpt-4o-audio-preview`, `gpt-4o-realtime-preview`

**Save these values**:
- Endpoint: `https://<your-openai-name>.openai.azure.com/`
- API Key: From Keys and Endpoint section

---

### 3. **Azure AI Search (Cognitive Search)**
**Service**: Azure AI Search  
**Purpose**: Vector search and document indexing

**Steps**:
1. Search for "Azure AI Search" → Create
2. **Resource group**: Your resource group
3. **Service name**: `cog-search-rag-agents` (must be globally unique)
4. **Location**: Same as resource group
5. **Pricing tier**: Standard (or Basic for dev/test)
6. **Replicas**: 1
7. **Partitions**: 1
8. **Hosting mode**: Default
9. Under **Features** tab, enable **Semantic search**
10. Click **Review + Create** → **Create**

**Save these values**:
- Endpoint: `https://<search-name>.search.windows.net`
- Admin Key: From Keys section

---

### 4. **Azure Cognitive Services (Multi-Service)**
**Service**: Cognitive Services  
**Purpose**: AI enrichment for documents

**Steps**:
1. Search for "Cognitive Services" → Create
2. Select **Cognitive Services** (multi-service)
3. **Resource group**: Your resource group
4. **Region**: Same region
5. **Name**: `cognitive-service-rag`
6. **Pricing tier**: S0
7. Accept Responsible AI terms
8. Click **Review + Create** → **Create**

**Save these values**:
- Endpoint: From Keys and Endpoint
- API Key: From Keys and Endpoint

---

### 5. **Azure AI Document Intelligence (Form Recognizer)**
**Service**: Document Intelligence  
**Purpose**: Parse complex PDFs

**Steps**:
1. Search for "Document Intelligence" → Create
2. **Resource group**: Your resource group
3. **Region**: Same region
4. **Name**: `form-recognizer-rag`
5. **Pricing tier**: S0
6. Click **Review + Create** → **Create**

**Save these values**:
- Endpoint: `https://<form-recognizer-name>.cognitiveservices.azure.com`
- API Key: From Keys and Endpoint

---

### 6. **Azure SQL Database**
**Service**: SQL Database  
**Purpose**: Store structured data (COVID statistics)

**Steps**:
1. Search for "SQL Database" → Create
2. **Resource group**: Your resource group
3. **Database name**: `SampleDB`
4. **Server**: Create new
   - **Server name**: `sql-server-rag-agents` (globally unique)
   - **Location**: Same region
   - **Authentication**: SQL authentication
   - **Server admin login**: Choose username (e.g., `sqladmin`)
   - **Password**: Choose strong password
5. **Compute + storage**: Standard tier (S0 or S1)
6. Under **Networking** tab:
   - **Connectivity method**: Public endpoint
   - **Allow Azure services**: YES
   - **Add current client IP**: YES
7. Click **Review + Create** → **Create**

**Save these values**:
- Server name: `<sql-server-name>.database.windows.net`
- Database name: `SampleDB`
- Admin username: Your chosen username
- Admin password: Your chosen password

---

### 7. **Azure Cosmos DB**
**Service**: Cosmos DB (NoSQL)  
**Purpose**: Store conversation history and agent state

**Steps**:
1. Search for "Azure Cosmos DB" → Create
2. Select **Azure Cosmos DB for NoSQL**
3. **Resource group**: Your resource group
4. **Account name**: `cosmosdb-rag-agents` (globally unique)
5. **Location**: Same region
6. **Capacity mode**: Serverless
7. **Apply Free Tier Discount**: If available and desired
8. Click **Review + Create** → **Create**

**After creation, create database and container**:
1. Go to Data Explorer → New Database
   - **Database id**: `conversations`
   - **Provision throughput**: Leave unchecked (serverless)
2. Click on database → New Container
   - **Container id**: `chat_history`
   - **Partition key**: `/user_id`
   - **Default TTL**: 1000 seconds (optional)

**Save these values**:
- Endpoint: From Keys section
- Primary Key: From Keys section
- Connection String: From Keys section
- Database name: `conversations`
- Container name: `chat_history`

---

### 8. **Azure Storage Account**
**Service**: Storage Account  
**Purpose**: Store documents for indexing

**Steps**:
1. Search for "Storage Account" → Create
2. **Resource group**: Your resource group
3. **Storage account name**: `blobstoragerag` (lowercase, globally unique)
4. **Region**: Same region
5. **Performance**: Standard
6. **Redundancy**: LRS (Locally-redundant storage)
7. Click **Review + Create** → **Create**

**After creation, create containers**:
1. Go to Containers → + Container
2. Create these three containers:
   - `books`
   - `cord19`
   - `friends`
3. For each container, set **Public access level** to "Private"

**Generate SAS Token**:
1. Go to **Shared access signature** (under Security + networking)
2. **Allowed services**: Blob
3. **Allowed resource types**: Container, Object
4. **Allowed permissions**: Read, Write, Delete, List, Add, Create
5. **Start and expiry date/time**: Set appropriate dates (e.g., 1 year)
6. Click **Generate SAS and connection string**

**Save these values**:
- Storage account name: `blobstoragerag`
- Connection string: From Access keys section
- SAS token: The generated SAS token (starts with `?sv=...`)

---

### 9. **Bing Search API**
**Service**: Bing Search v7  
**Purpose**: Enable web search capabilities

**Steps**:
1. Search for "Bing Search" → Create
2. **Name**: `bing-search-rag`
3. **Subscription**: Your subscription
4. **Pricing tier**: S1
5. **Resource group**: Your resource group
6. Click **Create**

**Save these values**:
- API Key: From Keys and Endpoint

---

### 10. **Azure Speech Service**
**Service**: Speech Services  
**Purpose**: Audio input/output capabilities

**Steps**:
1. Search for "Speech Services" → Create
2. **Resource group**: Your resource group
3. **Region**: Same region
4. **Name**: `speechservice-rag`
5. **Pricing tier**: S0
6. **Networking**: Allow all networks
7. Click **Review + Create** → **Create**

**Save these values**:
- Endpoint: From Keys and Endpoint
- API Key: From Keys and Endpoint

---

### 11. **Azure App Service Plan & Web Apps**
**Service**: App Service  
**Purpose**: Host backend (Bot) and frontend (Web UI)

#### Create App Service Plan:
1. Search for "App Service Plan" → Create
2. **Resource group**: Your resource group
3. **Name**: `asp-rag-agents`
4. **Operating System**: Linux
5. **Region**: Same region
6. **Pricing tier**: P2v3 (or B3/S3 for smaller workload)
7. Click **Review + Create** → **Create**

#### Create Backend Web App (Bot Service):
1. Search for "Web App" → Create
2. **Resource group**: Your resource group
3. **Name**: `backend-rag-agents` (globally unique)
4. **Publish**: Code
5. **Runtime stack**: Python 3.11
6. **Operating System**: Linux
7. **Region**: Same region
8. **App Service Plan**: Select the one you created
9. Click **Review + Create** → **Create**

#### Create Frontend Web App:
1. Search for "Web App" → Create
2. **Resource group**: Your resource group
3. **Name**: `frontend-rag-agents` (globally unique)
4. **Publish**: Code
5. **Runtime stack**: Python 3.11
6. **Operating System**: Linux
7. **Region**: Same region
8. **App Service Plan**: Select the same plan
9. Click **Review + Create** → **Create**

---

### 12. **Azure Bot Service**
**Service**: Azure Bot  
**Purpose**: Multi-channel bot interface

**Prerequisites**: You need an Azure AD App Registration first.

#### Create App Registration:
1. Go to **Azure Active Directory** → **App registrations** → New registration
2. **Name**: `RAG-Agents-Bot`
3. **Supported account types**: Single tenant
4. Click **Register**
5. **Save Application (client) ID**
6. Go to **Certificates & secrets** → New client secret
7. **Description**: `bot-secret`
8. **Expires**: 24 months
9. **Save the Secret Value** (you won't see it again!)

#### Create Bot Service:
1. Search for "Azure Bot" → Create
2. **Bot handle**: `bot-rag-agents` (globally unique)
3. **Subscription**: Your subscription
4. **Resource group**: Your resource group
5. **Pricing tier**: Standard S1
6. **Microsoft App ID**: Use existing app registration
   - Paste your App Registration **Client ID**
7. **Tenant ID**: Your tenant ID (from App Registration)
8. Click **Review + Create** → **Create**

**After creation**:
1. Go to Bot → Configuration
2. **Messaging endpoint**: `https://<your-backend-webapp>.azurewebsites.net/api/messages`
3. Click **Apply**

**Save these values**:
- App ID: Your App Registration Client ID
- App Secret: Your App Registration Secret Value
- Bot Service Name: `bot-rag-agents`

---

## Summary of Values to Save

Create a `credentials.env` file with these values:

```bash
# Azure OpenAI
AZURE_OPENAI_ENDPOINT=https://<openai-name>.openai.azure.com/
AZURE_OPENAI_API_KEY=<your-openai-key>
AZURE_OPENAI_MODEL_NAME=gpt-4o
AZURE_OPENAI_EMBEDDING_MODEL_NAME=text-embedding-3-large
AZURE_OPENAI_API_VERSION=2024-08-01-preview

# Azure AI Search
AZURE_SEARCH_ENDPOINT=https://<search-name>.search.windows.net
AZURE_SEARCH_KEY=<your-search-admin-key>

# Cognitive Services
COG_SERVICES_NAME=<cognitive-service-name>
COG_SERVICES_KEY=<cognitive-service-key>

# Form Recognizer
FORM_RECOGNIZER_ENDPOINT=https://<form-recognizer-name>.cognitiveservices.azure.com
FORM_RECOGNIZER_KEY=<form-recognizer-key>

# Azure SQL
SQL_SERVER_NAME=<sql-server-name>.database.windows.net
SQL_SERVER_DATABASE=SampleDB
SQL_SERVER_USERNAME=<your-admin-username>
SQL_SERVER_PASSWORD=<your-admin-password>

# Cosmos DB
AZURE_COSMOSDB_ENDPOINT=<cosmos-endpoint>
AZURE_COSMOSDB_KEY=<cosmos-primary-key>
AZURE_COSMOSDB_NAME=conversations
AZURE_COSMOSDB_CONTAINER_NAME=chat_history

# Blob Storage
BLOB_STORAGE_ACCOUNT=<storage-account-name>
BLOB_CONNECTION_STRING=<connection-string>
BLOB_SAS_TOKEN=<sas-token>

# Bing Search
BING_SUBSCRIPTION_KEY=<bing-search-key>

# Speech Service
SPEECH_SERVICE_KEY=<speech-service-key>
SPEECH_SERVICE_REGION=<your-region>

# Bot Service
AZURE_APP_ID=<app-registration-client-id>
AZURE_APP_SECRET=<app-registration-secret-value>
BOT_SERVICE_NAME=bot-rag-agents

# Web Apps
BACKEND_WEBAPP_NAME=backend-rag-agents
FRONTEND_WEBAPP_NAME=frontend-rag-agents
```

---

## Next Steps

After creating all resources:

1. **Upload sample documents** to the blob storage containers
2. **Run the notebooks** in order (01, 02, 03, etc.) to:
   - Index documents in Azure AI Search
   - Populate SQL database with sample data
   - Test the agents
3. **Deploy the backend and frontend** applications to the App Services
4. **Configure the Bot Service** with the messaging endpoint

---

## Cost Estimates

Approximate monthly costs (varies by usage):
- Azure OpenAI: $50-500 (depends on token usage)
- Azure AI Search Standard: ~$250
- Cosmos DB Serverless: $0-50 (depends on usage)
- SQL Database S1: ~$30
- Storage Account: $1-5
- App Service P2v3: ~$150
- Other services: $20-50

**Total estimated**: $500-1000/month

You can reduce costs by:
- Using Basic tier for AI Search during development
- Using Free tier for some Cognitive Services
- Scaling down App Service plans when not in use

---

## Troubleshooting

### Can't find a service?
Make sure you're searching in the Azure Portal marketplace with the exact service names.

### Deployment fails?
Check that:
- Names are globally unique (especially storage accounts, search, OpenAI)
- You have quota for Azure OpenAI in your subscription
- All services are in the same region (where possible)

### Missing permissions?
You need **Contributor** role on the resource group or subscription.

---

## Resource Overview Diagram

```
Resource Group: rg-rag-agents-accelerator
│
├── Azure OpenAI Service (gpt-4o, embeddings)
├── Azure AI Search (document indexing, vector search)
├── Cognitive Services (AI enrichment)
├── Document Intelligence (PDF parsing)
├── SQL Database (structured data)
├── Cosmos DB (conversation history)
├── Storage Account (document storage)
│   ├── Container: books
│   ├── Container: cord19
│   └── Container: friends
├── Bing Search (web search)
├── Speech Service (audio)
├── App Service Plan
│   ├── Backend Web App (Bot API)
│   └── Frontend Web App (Streamlit UI)
└── Bot Service (multi-channel bot)
```

---

Good luck with your deployment! 🚀
