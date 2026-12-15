#!/bin/bash

set -e

##############################################
# AO Bulk Export — Slack/Jira Smoke Test (V5)
#
# Created by: Arham Dharewa
#
# Does NOT download files.
# Prompts include Senior Lead Reviewer (1-6).
# Creates Jira only if operator answers yes (token: env → Keychain → V5 default),
# asks Slack yes/no, POSTs webhook only when Slack = yes.
##############################################

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

SUCCESS=6
SKIPPED=0
FAILED=1
TOTAL_FILES=7

SLACK_WEBHOOK_URL="${SLACK_WEBHOOK_URL:-https://hooks.slack.com/triggers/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}"
JIRA_EMAIL='adharewa@rippling.com'
# Scopes: classic read:jira-work + write:jira-work
JIRA_API_TOKEN_DEFAULT='ATATT3xFfGF0OP_nI3sBjf6eXRigPGTcj1VZJAj5UAH7-2x48wn395CQhTCZggDpeis-w9_0suynsn-P8zVmPRu3Y9-qf0QF9SBjD13_8EiyA1HDGlFouXCvqjS_fyyjh8mQKs_KHr8aaOZmUtFd0RhNttDcTyGu8XDTosLjSefjhJ4GqnWgS9I=04958D2C'
if [ -z "${JIRA_API_TOKEN:-}" ]; then
    JIRA_API_TOKEN="$(security find-generic-password -a 'adharewa@rippling.com' -s 'ao-bulk-export-jira-api-token' -w 2>/dev/null || true)"
fi
JIRA_API_TOKEN="${JIRA_API_TOKEN:-$JIRA_API_TOKEN_DEFAULT}"
JIRA_SITE_URL="${JIRA_SITE_URL:-https://rippling.atlassian.net}"
JIRA_CLOUD_ID="${JIRA_CLOUD_ID:-969226a5-2105-49eb-a9f7-e3852660973e}"
JIRA_API_BASE="${JIRA_API_BASE:-https://api.atlassian.com/ex/jira/${JIRA_CLOUD_ID}}"
Jira_link=''
Senior_Lead_Reviewer=''

json_escape() {
    local s=$1
    s=${s//\\/\\\\}
    s=${s//\"/\\\"}
    s=${s//$'\t'/\\t}
    s=${s//$'\r'/\\r}
    s=${s//$'\n'/\\n}
    printf '%s' "$s"
}

build_slack_workflow_payload() {
    printf '{"Case":"%s","EntityName":"%s","CompanyName":"%s","User_mail":"%s","UserID":"%s","Rest_of_Details":"%s","CID":"%s","Jira_link":"%s","Senior_Lead_Reviewer":"%s"}' \
        "$(json_escape "$Case")" \
        "$(json_escape "$EntityName")" \
        "$(json_escape "$CompanyName")" \
        "$(json_escape "$User_mail")" \
        "$(json_escape "$UserID")" \
        "$(json_escape "$Rest_of_Details")" \
        "$(json_escape "$CID")" \
        "$(json_escape "$Jira_link")" \
        "$(json_escape "$Senior_Lead_Reviewer")"
}

echo -e "${CYAN}==========================================${NC}"
echo -e "${CYAN}AO Slack/Jira Smoke Test V5${NC}"
echo -e "${CYAN}==========================================${NC}"
echo ""

while [ -z "${Case:-}" ]; do read -r -p "Case: " Case; done
while [ -z "${CompanyName:-}" ]; do read -r -p "CompanyName: " CompanyName; done
while [ -z "${EntityName:-}" ]; do read -r -p "EntityName [Smoke Entity]: " e; EntityName="${e:-Smoke Entity}"; done
while [ -z "${User_mail:-}" ]; do read -r -p "User_mail: " User_mail; done
while [ -z "${UserID:-}" ]; do read -r -p "UserID: " UserID; done
while [ -z "${CID:-}" ]; do read -r -p "CID: " CID; done

while [ -z "$Senior_Lead_Reviewer" ]; do
    echo ""
    echo "Select Senior Lead Reviewer:"
    echo "  1) Satvik Mishra          <smishra@rippling.com>"
    echo "  2) Pratisruti Roy         <proy@rippling.com>"
    echo "  3) Jake Sagadraca         <jsagadraca@rippling.com>"
    echo "  4) Padmanabh Kshirsagar   <pkshirsagar@rippling.com>"
    echo "  5) Vee Tamang             <btamang@rippling.com>
  6) Arham Dharewa          <adharewa@rippling.com>"
    read -r -p "Enter option (1-6): " SLR_OPTION
    case "$SLR_OPTION" in
        1) Senior_Lead_Reviewer='smishra@rippling.com' ;;
        2) Senior_Lead_Reviewer='proy@rippling.com' ;;
        3) Senior_Lead_Reviewer='jsagadraca@rippling.com' ;;
        4) Senior_Lead_Reviewer='pkshirsagar@rippling.com' ;;
        1) Senior_Lead_Reviewer='smishra@rippling.com' ;;
        2) Senior_Lead_Reviewer='proy@rippling.com' ;;
        3) Senior_Lead_Reviewer='jsagadraca@rippling.com' ;;
        4) Senior_Lead_Reviewer='pkshirsagar@rippling.com' ;;
        5) Senior_Lead_Reviewer='btamang@rippling.com' ;;
        6) Senior_Lead_Reviewer='adharewa@rippling.com' ;;
        *) echo -e "${YELLOW}Invalid option. Please enter 1-6.${NC}" ;;
    esac
done

if [ "$FAILED" -gt 0 ]; then
    ACTION_LINE='Action needed: one or more downloads failed - re-check before upload.'
else
    ACTION_LINE=''
fi

Rest_of_Details=$(cat <<EOF
====================
RESULTS
====================
Successful:       ${SUCCESS}
Skipped existing: ${SKIPPED}
Failed:           ${FAILED}
Files attempted:  ${TOTAL_FILES}
Download folder:  ${EntityName}
${ACTION_LINE:+
${ACTION_LINE}}
EOF
)

CREATE_JIRA=''
while true; do
    read -r -p "Create Jira issue? (yes/no): " CREATE_JIRA
    case "$(printf '%s' "$CREATE_JIRA" | tr '[:upper:]' '[:lower:]')" in
        yes|y)
            if [ -n "$JIRA_API_TOKEN" ]; then
                summary="AO Bulk Export Review — ${CompanyName} / ${EntityName} (${Case})"
                description=$(cat <<EOF
Smoke test issue from AO Bulk Export script.

Requester (Slack User_mail): ${User_mail}
Requester (Slack UserID): ${UserID}
Senior Lead Reviewer: ${Senior_Lead_Reviewer}
Case: ${Case}
CID: ${CID}
Company: ${CompanyName}
Entity: ${EntityName}
EOF
)
                payload=$(printf '{"fields":{"project":{"key":"AOPS"},"summary":"%s","issuetype":{"name":"Task"},"labels":["ao-bulk-export","review-request"],"description":"%s"}}' \
                    "$(json_escape "$summary")" "$(json_escape "$description")")
                echo -e "${BLUE}Creating Jira issue in AOPS...${NC}"
                response="$(curl -sS -w $'\n%{http_code}' -u "${JIRA_EMAIL}:${JIRA_API_TOKEN}" \
                    -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' \
                    --data-binary "$payload" "${JIRA_API_BASE}/rest/api/2/issue" 2>&1)" || true
                http_code="$(printf '%s\n' "$response" | tail -n 1)"
                body="$(printf '%s\n' "$response" | sed '$d')"
                echo -e "${BLUE}Jira HTTP ${http_code}${NC}"
                if [ "$http_code" = "201" ] || [ "$http_code" = "200" ]; then
                    key="$(printf '%s' "$body" | sed -n 's/.*"key"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
                    Jira_link="${JIRA_SITE_URL}/browse/${key}"
                    echo -e "${GREEN}Jira created: ${key}${NC}"
                    echo -e "${BLUE}${Jira_link}${NC}"
                else
                    Jira_link='n/a'
                    echo -e "${YELLOW}Jira create failed; Jira_link=n/a${NC}"
                    echo "$body"
                fi
            else
                Jira_link='n/a'
                echo -e "${YELLOW}No Jira API token available — Jira_link=n/a${NC}"
            fi
            break
            ;;
        no|n)
            Jira_link='n/a'
            echo -e "${YELLOW}Jira skipped by operator.${NC}"
            break
            ;;
        *)
            echo -e "${YELLOW}Please answer yes or no.${NC}"
            ;;
    esac
done

SEND_SLACK=''
while true; do
    read -r -p "Send Slack notification? (yes/no): " SEND_SLACK
    case "$(printf '%s' "$SEND_SLACK" | tr '[:upper:]' '[:lower:]')" in
        yes|y)
            payload="$(build_slack_workflow_payload)"
            echo ""
            echo -e "${BLUE}Payload:${NC}"
            echo "$payload"
            echo ""
            response="$(curl -sS -w $'\n%{http_code}' -X POST \
                -H 'Content-Type: application/json' \
                --data-binary "$payload" \
                "$SLACK_WEBHOOK_URL" 2>&1)" || true
            http_code="$(printf '%s\n' "$response" | tail -n 1)"
            body="$(printf '%s\n' "$response" | sed '$d')"
            if [ "$http_code" = "200" ]; then
                echo -e "${GREEN}Slack workflow triggered (${http_code}).${NC}"
                echo "$body"
            else
                echo -e "${YELLOW}Slack workflow failed (${http_code}).${NC}"
                echo "$body"
            fi
            break
            ;;
        no|n)
            echo -e "${YELLOW}Slack notification skipped.${NC}"
            break
            ;;
        *)
            echo -e "${YELLOW}Please answer yes or no.${NC}"
            ;;
    esac
done

echo ""
echo -e "${GREEN}Smoke test complete.${NC}"
echo -e "${BLUE}Senior_Lead_Reviewer:${NC} $Senior_Lead_Reviewer"
echo -e "${BLUE}Jira_link:${NC} $Jira_link"
