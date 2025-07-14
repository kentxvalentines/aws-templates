#!/bin/bash

# Script to create and publish a Lambda layer for pymysql

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

LAYER_NAME="pymysql-layer"
REGION=$(aws configure get region)
if [ -z "$REGION" ]; then
    REGION="us-east-1"
fi

echo -e "${YELLOW}Creating directory structure for Lambda layer...${NC}"
mkdir -p python

echo -e "${YELLOW}Installing pymysql using pip...${NC}"
if ! command -v python3 -m pip &> /dev/null
then
    echo -e "${RED}Error: pip is not installed. Please install pip to continue.${NC}"
    exit 1
fi
python3 -m pip install pymysql -t ./python

echo -e "${YELLOW}Zipping the layer content...${NC}"
zip -r pymysql-layer.zip python

echo -e "${YELLOW}Publishing Lambda layer to AWS in region $REGION...${NC}"
LAYER_ARN=$(aws lambda publish-layer-version \
    --layer-name "$LAYER_NAME" \
    --description "PyMySQL dependency for Lambda" \
    --zip-file fileb://pymysql-layer.zip \
    --compatible-runtimes python3.9 \
    --region "$REGION" \
    --query LayerVersionArn --output text)

if [ $? -eq 0 ]; then
    echo -e "${GREEN}Lambda layer created successfully!${NC}"
    echo -e "Layer Version ARN: ${GREEN}$LAYER_ARN${NC}"
    echo -e "${YELLOW}Please provide this ARN to continue the setup.${NC}"
else
    echo -e "${RED}Failed to create Lambda layer. Please check the AWS CLI output above.${NC}"
fi

echo -e "${YELLOW}Cleaning up local files...${NC}"
rm -rf python
rm pymysql-layer.zip
